#!/usr/bin/env bash
# repo-vibe-check: collects and pre-aggregates git data for the survey report.
# Writes ONE consolidated data file — percentages, bus factor, the churn×bug
# danger-zone join, and the ▇ text bars are all precomputed here so the report
# generator reads a single small artifact and never does arithmetic.
# Read-only: never modifies the repository.
#
# Usage: collect_git_data.sh [output_file] [source_subdir] [repo_dir]
#   output_file    consolidated data file (default: /tmp/repo-vibe-check/survey-data.txt)
#   source_subdir  subdir to scope churn/bug/TODO analysis to, e.g. src (default: repo root)
#   repo_dir       path to the target repository (default: current directory)

set -uo pipefail

OUT="${1:-/tmp/repo-vibe-check/survey-data.txt}"
SRC="${2:-.}"
REPO="${3:-.}"

# Resolve a relative output path against the invoking directory, not the target repo.
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT" ;; esac

cd "$REPO" 2>/dev/null || {
  echo "ERROR: cannot cd into '$REPO'" >&2
  exit 1
}
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
  echo "ERROR: '$REPO' is not inside a git repository" >&2
  exit 1
}

cd "$(git rev-parse --show-toplevel)"
mkdir -p "$(dirname "$OUT")"
TMPD="$(mktemp -d)"
trap 'rm -rf "$TMPD"' EXIT
: > "$OUT"

sec() { printf '\n== %s ==\n' "$1" >> "$OUT"; }

# Turn `sort | uniq -c` style input ("  COUNT LABEL") into "COUNT  BAR  LABEL" rows,
# bars scaled to the largest count in the batch.
bars() { # bars [width]
  awk -v w="${1:-20}" '
    { n++; cnt[n] = $1 + 0; line = $0; sub(/^ *[0-9]+ +/, "", line); lab[n] = line
      if (cnt[n] > max) max = cnt[n] }
    END { for (i = 1; i <= n; i++) printf "%7d  %s  %s\n", cnt[i], bar(cnt[i]), lab[i] }
    function bar(v,  b, l, j) {
      l = (max > 0) ? int(v * w / max + 0.5) : 0
      if (v > 0 && l == 0) l = 1
      b = ""; for (j = 0; j < l; j++) b = b "▇"
      return b
    }'
}

# ---------- Vitals ----------
sec "VITALS"
{
  echo "repo_name: $(basename "$(git rev-parse --show-toplevel)")"
  echo "first_commit: $(git log --reverse --format='%ad' --date=short | head -1)"
  echo "last_commit: $(git log -1 --format='%ad' --date=short)"
  echo "total_commits: $(git rev-list --count HEAD)"
  echo "tracked_files: $(git ls-files | wc -l | tr -d ' ')"
  echo "default_branch: $(git rev-parse --abbrev-ref HEAD)"
  echo "scoped_to: $SRC"
} >> "$OUT"

# ---------- Language mix ----------
sec "LANGUAGES (share of tracked files, top 12 extensions)"
TRACKED="$(git ls-files | wc -l | tr -d ' ')"
git ls-files | sed -n 's/.*\.\([A-Za-z0-9_]\{1,10\}\)$/\1/p' \
  | sort | uniq -c | sort -nr | head -12 \
  | awk -v total="$TRACKED" -v w=20 '
      { n++; cnt[n] = $1 + 0; lab[n] = $2; if (cnt[n] > max) max = cnt[n] }
      END { for (i = 1; i <= n; i++)
              printf "%7d  %4.1f%%  %s  %s\n", cnt[i], cnt[i] * 100.0 / total, bar(cnt[i]), lab[i] }
      function bar(v,  b, l, j) {
        l = int(v * w / max + 0.5); if (v > 0 && l == 0) l = 1
        b = ""; for (j = 0; j < l; j++) b = b "▇"
        return b
      }' >> "$OUT"

# ---------- Churn ----------
# Top 40 kept for the danger-zone join; top 20 shown in the data file.
sec "LOAD-BEARING WALLS (file churn, last 1yr, scoped to $SRC, top 20)"
git log --format=format: --name-only --since="1 year ago" -- "$SRC" \
  | sed '/^$/d' | sort | uniq -c | sort -nr | head -40 > "$TMPD/churn_year"
head -20 "$TMPD/churn_year" | bars >> "$OUT"

sec "ACTIVE WORKSITE (file churn, last 2 months, top 10)"
git log --format=format: --name-only --since="2 months ago" -- "$SRC" \
  | sed '/^$/d' | sort | uniq -c | sort -nr | head -10 | bars >> "$OUT"

# ---------- Bug clusters ----------
sec "FOUNDATION CRACKS (bug-fix commits touching file, all history, top 20)"
git log -i -E --grep="fix|bug|broken" --name-only --format='' -- "$SRC" \
  | sed '/^$/d' | sort | uniq -c | sort -nr | head -40 > "$TMPD/bugs"
head -20 "$TMPD/bugs" | bars >> "$OUT"

sec "DANGER ZONE (files in BOTH churn top-40 and bug top-40)"
awk '
  NR == FNR { c = $1 + 0; line = $0; sub(/^ *[0-9]+ +/, "", line); churn[line] = c; next }
  { b = $1 + 0; line = $0; sub(/^ *[0-9]+ +/, "", line)
    if (line in churn) printf "%s | changes_1yr: %d | bug_fix_hits: %d\n", line, churn[line], b }
' "$TMPD/churn_year" "$TMPD/bugs" >> "$OUT"

# ---------- Occupancy ----------
git shortlog -sn --no-merges HEAD > "$TMPD/authors_all"
git shortlog -sn --no-merges --since="6 months ago" HEAD > "$TMPD/authors_6mo"

sec "OCCUPANCY (all-time, top 10; GHOST = no commits in last 6 months)"
awk -F'\t' '
  NR == FNR { recent[$2] = 1; next }
  { total += $1; n++; c[n] = $1 + 0; a[n] = $2 }
  END {
    printf "contributors_all_time: %d\n", n
    cum = 0
    for (i = 1; i <= n && i <= 10; i++) {
      cum += c[i]
      printf "%2d. %-30s %6d commits  %5.1f%%  cum %5.1f%%  %s\n",
        i, a[i], c[i], c[i] * 100.0 / total, cum * 100.0 / total,
        (a[i] in recent ? "ACTIVE" : "GHOST")
    }
    if (n > 10) {
      rest = total; for (i = 1; i <= 10; i++) rest -= c[i]
      printf "    (+%d others, %d commits, %.1f%%)\n", n - 10, rest, rest * 100.0 / total
    }
    bus = 0; cum = 0
    for (i = 1; i <= n; i++) { if (cum < total / 2.0) { cum += c[i]; bus++ } }
    printf "bus_factor_50pct_all_time: %d\n", bus
  }
' "$TMPD/authors_6mo" "$TMPD/authors_all" >> "$OUT"

sec "OCCUPANCY (last 6 months, top 5)"
awk -F'\t' '
  { total += $1; n++; c[n] = $1 + 0; a[n] = $2 }
  END {
    printf "contributors_last_6mo: %d\n", n
    for (i = 1; i <= n && i <= 5; i++)
      printf "%2d. %-30s %5d commits  %5.1f%%\n", i, a[i], c[i], c[i] * 100.0 / total
    bus = 0; cum = 0
    for (i = 1; i <= n; i++) { if (cum < total / 2.0) { cum += c[i]; bus++ } }
    printf "bus_factor_50pct_6mo: %d\n", bus
  }
' "$TMPD/authors_6mo" >> "$OUT"

# ---------- Velocity ----------
git log --format='%ad' --date=format:'%Y-%m' > "$TMPD/months"

sec "SETTLEMENT HISTORY (commits per quarter, full history)"
awk '{ m = substr($0, 6, 2) + 0; printf "%s-Q%d\n", substr($0, 1, 4), int((m - 1) / 3) + 1 }' "$TMPD/months" \
  | sort | uniq -c | bars 24 >> "$OUT"

sec "RECENT VELOCITY (commits per month, last 13 months)"
sort "$TMPD/months" | uniq -c | tail -13 | bars 24 >> "$OUT"
echo "peak_month: $(sort "$TMPD/months" | uniq -c | sort -nr | head -1 | awk '{ print $2 " (" $1 " commits)" }')" >> "$OUT"

# ---------- Firefighting ----------
sec "EMERGENCY REPAIRS (revert/hotfix/rollback commits, last 1yr, newest first)"
git log --format='%ad %s' --date=short --since="1 year ago" \
  | grep -iE 'revert|hotfix|emergency|rollback' > "$TMPD/fires" || true
{
  echo "total: $(wc -l < "$TMPD/fires" | tr -d ' ')"
  head -40 "$TMPD/fires"
} >> "$OUT"

# ---------- Deferred maintenance ----------
sec "DEFERRED MAINTENANCE (TODO/FIXME/HACK/XXX markers in $SRC, top 10 files)"
{
  echo "total_markers: $(git grep -iE 'TODO|FIXME|HACK|XXX' -- "$SRC" 2>/dev/null | wc -l | tr -d ' ')"
  git grep -c -iE 'TODO|FIXME|HACK|XXX' -- "$SRC" 2>/dev/null | sort -t: -k2 -nr | head -10
} >> "$OUT" || true

# ---------- Lockfile staleness ----------
sec "MATERIALS (dependency lockfile staleness)"
for f in package-lock.json yarn.lock pnpm-lock.yaml bun.lockb Gemfile.lock \
         poetry.lock uv.lock Cargo.lock go.sum composer.lock requirements.txt; do
  if git ls-files --error-unmatch "$f" >/dev/null 2>&1; then
    echo "$f | last touched: $(git log -1 --format='%ad (%ar)' --date=short -- "$f")" >> "$OUT"
  fi
done

# ---------- Work patterns ----------
sec "WORK PATTERNS (last 1yr, contributor-local timestamps)"
git log --format='%ad' --date=format:'%H' --since="1 year ago" > "$TMPD/hours"
awk '{ t++; h = $0 + 0; if (h >= 22 || h <= 5) ah++ }
     END { if (t > 0) printf "after_hours_pct: %.1f  (22:00-05:59; %d of %d commits)\n", ah * 100.0 / t, ah, t
           else print "after_hours_pct: no commits in window" }' "$TMPD/hours" >> "$OUT"
git log --format='%ad' --date=format:'%u' --since="1 year ago" \
  | awk '{ t++; if ($0 + 0 >= 6) wk++ }
         END { if (t > 0) printf "weekend_pct: %.1f  (%d of %d commits)\n", wk * 100.0 / t, wk, t }' >> "$OUT"
sort "$TMPD/hours" | uniq -c | bars 16 >> "$OUT"

echo "Data collected: $OUT ($(wc -c < "$OUT" | tr -d ' ') bytes)"
