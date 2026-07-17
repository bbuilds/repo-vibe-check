# repo-vibe-check

A Claude skill that runs a **structural survey** of any git repository and generates a
standalone HTML diagnostic report. A visual story of the `git log` if you will.

Git history is the building's maintenance log. This skill reads it and files a
surveyor's report: where the load-bearing files are, where the foundation is cracking,
who actually built the place, and whether the crew is renovating or firefighting.

## What's in the report

| Section | What it tells you |
|---|---|
| **Site Overview** | Repo age, size, contributors, language mix |
| **Load-Bearing Walls** | Churn hotspots (1-year + 2-month windows) |
| **Foundation Cracks** | The Danger Zone: files that are both high-churn *and* high-bug |
| **Occupancy Records** | Bus factor, with "ghost" contributors who've gone quiet |
| **Settlement History** | Commit velocity over the repo's full life, cliffs annotated |
| **Emergency Repairs** | Revert/hotfix timeline — deploy fear made visible |
| **Deferred Maintenance** | TODO/FIXME register + dependency lockfile staleness |
| **Surveyor's Notes** | Written assessment, a recommended reading order, and honest caveats |

The output is a single `repo-survey.html` file: zero external dependencies, no network
requests, works on an airgapped machine, print-friendly for handing to a client. No
data ever leaves the repo.

## Install

**Claude Code — personal (all projects):**

```bash
git clone https://github.com/bbuilds/repo-vibe-check.git ~/.claude/skills/repo-vibe-check
```

**Claude Code — project-level (share with your team via the repo):**

```bash
git clone https://github.com/bbuilds/repo-vibe-check.git .claude/skills/repo-vibe-check
```

Start a new Claude Code session and run `/skills` to confirm it loaded.

**Claude.ai / Claude Desktop:** download `repo-vibe-check.skill` from the
[latest release](https://github.com/bbuilds/repo-vibe-check/releases) and upload it
under Settings → Skills.

## Use

Note: I run this on Sonnet and have had zero compliants. This doesn't need to be run on some beefy model but I didn't wanna lock it down the the skill. 

From inside any repository:

```
/repo-vibe-check
```

Or point it at another repo without leaving your session:

```
/repo-vibe-check ~/code/some-other-repo
```

Or just ask naturally: *"vibe-check this codebase"*, *"where should I start reading
this repo?"*, *"give me a health report on this project."*

Claude (or any LLM) runs the bundled collection script (read-only — it never touches your working
tree), reads the consolidated diagnostics, assigns a letter grade, and writes
`repo-survey.html` to the repo root.

## How it works

- `SKILL.md` — the surveyor's workflow: scoping rules, interpretation guidance
  (squash-merge caveats, absolute-vs-relative churn, commit-message discipline),
  and the grading rubric
- `scripts/collect_git_data.sh` — one idempotent, read-only pass that gathers and
  pre-aggregates all git data into a single file (percentages, bus factor, and the
  text-bar charts are computed here, not by the model)
- `references/report-design.md` — the design system so every report renders
  identically: a plain 2005-technical-document look, table-based data displays with
  pre-rendered text bars — no SVG, no JavaScript, nothing that can overlap

## Credit

The five core diagnostics are drawn from Ally Piechowski's excellent
[The Git Commands I Run Before Reading Any Code](https://piechowski.io/post/git-commands-before-reading-code/).

This skill adds the automation, interpretation, grading, and visualization layers.

## License

MIT — see [LICENSE](LICENSE).

---

Built by [Branden Builds](https://brandenbuilds.com) — where storytelling and code converge.
