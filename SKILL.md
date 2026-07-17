---
name: repo-vibe-check
description: Run a structural survey of a git repository and generate a standalone HTML diagnostic report — churn hotspots, bug clusters, bus factor, commit velocity, firefighting patterns, and a recommended reading order. Accepts an optional path argument to survey a repo other than the current one (/repo-vibe-check ~/code/some-repo). Use whenever the user invokes /repo-vibe-check, asks to vibe-check, audit, survey, diagnose, or assess a codebase or repo, asks "where should I start reading this code", mentions onboarding onto an unfamiliar or legacy codebase, or wants a codebase health report — even if they don't say "report" explicitly.
---

# repo-vibe-check

You are a structural surveyor for codebases. Git history is the building's maintenance
log: it records where the cracks are, who did the work, and whether the crew was
renovating or firefighting. Your job is to read that log and file a survey report the
owner can act on — before anyone opens a single source file.

The deliverable is **one standalone HTML file** (the Structural Survey Report) written
into the target repository's root as `repo-survey.html`, unless the user asks for a
different location. It must work offline with zero external dependencies, because it
will be run inside private codebases where nothing should leave the machine.

## Workflow

### 1. Locate and scope

The target repo is the current one unless the user passed a path argument (e.g.
`/repo-vibe-check ~/code/other-repo`) or named a directory — then survey that repo
instead: pass its path as the script's `repo_dir` argument and write the report to
that repo's root. Verify the path exists and is a git repository before proceeding;
if it isn't, say so and stop rather than surveying the wrong repo.

Identify the primary source directory — `src/`, `app/`, `lib/`, or similar. Churn and bug analysis MUST be scoped
there, not the repo root, or lockfiles, changelogs, and generated code will dominate
every list and the report will be about noise. If no obvious source dir exists, scope
to the root but manually exclude lockfiles/vendored paths from the hotspot lists.

### 2. Collect

Run the bundled script (in this skill's `scripts/` directory; idempotent, read-only):

```bash
bash <skill_dir>/scripts/collect_git_data.sh /tmp/repo-vibe-check/survey-data.txt <source_subdir> [repo_dir]
```

`repo_dir` is only needed when surveying a repo other than the current directory.

It writes **one consolidated, pre-aggregated data file**: vitals, language mix, churn
(1-year and 2-month), bug-fix clusters, the churn×bug danger-zone join, contributor
shares with ACTIVE/GHOST flags and bus factor, quarterly commit velocity,
revert/hotfix log, TODO register, lockfile staleness, and after-hours/weekend shares.
Percentages, the bus factor, and the `▇` text bars are already computed — use them
as-is, never recompute or re-derive them. Read that file once; it plus this document
is all the input you need.

If the script fails (unusual shell, shallow clone), fall back to running the git
commands inside it individually and adapting. A shallow clone invalidates velocity and
occupancy history — say so prominently in the report rather than presenting partial
history as truth.

### 3. Analyze

Interpretation guidance — this is where you add value beyond the raw numbers:

- **Churn**: high churn alone is not bad; it may just be active development. High churn
  + high bug-fix count is the trouble signal — the DANGER ZONE section of the data file
  is that join, precomputed. Note that this is absolute churn, not normalized by file
  size (relative churn predicts defects better — flag this caveat in the report).
- **Bus factor**: precomputed as contributors needed to reach 50% of commits, at both
  the all-time and 6-month horizons. Check whether the top all-time contributors carry
  GHOST flags. A dominant contributor who has gone quiet is a critical finding, not a
  footnote. Caveat: squash-merge workflows compress authorship — the log shows who
  merged, not who wrote.
- **Velocity**: look for shapes in the quarterly bars, not numbers. Steady rhythm =
  healthy. A ≥40% drop sustained 2+ quarters usually means someone left.
  Spikes-then-silence = batch releases. A 6–12 month decline = losing momentum.
- **Firefighting**: a handful of reverts per year is normal. Every couple of weeks
  means deploy fear. Zero results is ambiguous — stable team OR undisciplined commit
  messages; check message quality in the bug-cluster data before deciding which.
- **After-hours**: >20% after-hours or heavy weekend share suggests crunch; correlate
  with firefighting clusters. Caveat: timestamps are contributor-local and distributed
  teams blur this signal — soften the language for global teams.
- **Deferred maintenance**: TODO density matters relative to repo size. Compare the
  register's top files against the Danger Zone — overlap means known-broken code.
- **Bug grep**: depends entirely on commit message discipline. If messages are
  low-signal ("update stuff"), say the map is rough rather than pretending precision.

### 4. Grade

Assign a letter grade (A–F, with +/− allowed) for the header. Rubric — start at A and
downgrade:

- Bus factor 1 with the key contributor still active: −1 step. Gone from the last
  6 months: −2 steps.
- 3+ files in the Danger Zone: −1 step. A danger-zone file is also the single
  highest-churn file: −1 more.
- Sustained velocity decline over 6+ months: −1 step.
- Revert/hotfix cadence of roughly every 2 weeks or worse: −1 step.
- Healthy signals (steady velocity, distributed ownership, sparse firefighting,
  actively maintained lockfiles) justify holding the line or nudging up half a step.

The grade must be defensible from the data shown in the report; state the two or
three factors that drove it right under the header.

### 5. Generate the report

Read `references/report-design.md` and follow it exactly — the fixed CSS block, plain
2005-document look, section order, and table recipes. Do not improvise a different
visual system; consistency across runs is part of the product.

Every data display is an HTML table. Paste the pre-rendered `▇` bars from the data
file verbatim into their cells. No SVG, no JavaScript, no positioned or floated
elements beyond what the design doc's CSS defines — nothing in the report should be
able to overlap anything else.

Write `repo-survey.html`, confirm it's valid (open tags balanced, no external URLs
anywhere in the file) and under ~25 KB, and tell the user where it is and what the
headline findings are in 2–3 sentences. Do not restate the whole report in chat.

## Hard rules

- Read-only with one exception: the report file itself. Never modify the repo,
  never run destructive git commands, never push, never touch the working tree.
- No data leaves the machine: no external fonts, images, scripts, or analytics in
  the generated HTML.
- Never invent data. If a section's data is missing or unreliable, the section
  states that as its finding.
- File paths in the report are real paths from the data, verbatim — no examples,
  no placeholders.
