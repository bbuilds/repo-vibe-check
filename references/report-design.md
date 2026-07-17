# Structural Survey Report — Design System

One standalone HTML file, zero external dependencies: no CDN fonts, no JS libraries,
no images, no network requests. It must render from disk on an airgapped machine and
print sanely.

The look is deliberately plain — a 2005-era technical document, not a dashboard.
White page, black serif prose, monospace data tables, default blue links. No dark
theme, no SVG, no JavaScript, no absolute positioning, no transforms, no floats
except the grade box. Every data display is an HTML table, and every "chart" is a
pre-rendered text bar (`▇▇▇▇`) copied **verbatim** from the data file — never redraw,
rescale, or recount a bar. Tables cannot overlap; that is the point.

Keep the final HTML under ~25 KB. Cap tables as specified below rather than dumping
every row the data file has.

## Voice

Write like a surveyor filing a report: factual, direct, dry wit allowed. Every section
opens with a one-line **finding** in plain language, then the data. Never pad. Numbers
do the talking.

## The only CSS allowed

Use exactly this style block, nothing more:

```html
<style>
  body { font-family: Georgia, "Times New Roman", serif; color: #000; background: #fff;
         max-width: 60em; margin: 2em auto; padding: 0 1em; line-height: 1.5; }
  h1 { font-size: 1.6em; margin-bottom: 0; }
  h2 { font-size: 1.15em; margin-top: 2em; border-bottom: 1px solid #000; padding-bottom: 2px; }
  .meta { color: #444; margin-top: 0.2em; }
  table { border-collapse: collapse; margin: 0.8em 0; font-size: 0.8em;
          font-family: Menlo, Consolas, "Courier New", monospace; }
  th, td { border: 1px solid #999; padding: 3px 8px; text-align: left; vertical-align: top; }
  th { background: #eee; }
  td.num { text-align: right; }
  code, .bar { font-family: Menlo, Consolas, "Courier New", monospace; }
  .bar { letter-spacing: -1px; white-space: nowrap; }
  .grade { float: right; border: 3px double #000; padding: 0.3em 0.9em; text-align: center;
           margin: 0 0 0.5em 1em; font-family: Menlo, Consolas, monospace; }
  .grade b { font-size: 2.4em; }
  .sound { color: #060; } .monitor { color: #665500; } .advisory { color: #995500; } .critical { color: #aa0000; }
  tr.danger td { background: #f6e4e4; }
  .box { border: 1px solid #999; background: #f7f7f7; padding: 0.7em 1em; margin: 1em 0; }
  hr { border: 0; border-top: 1px solid #999; margin: 2em 0; }
  @media print { body { max-width: none; } }
</style>
```

Severity mapping is consistent everywhere: sound = healthy, monitor = watch,
advisory = warning, critical = act now. Apply the classes to severity words and the
grade letter only — never decorate prose with color.

## Header and grade

```html
<div class="grade"><b>B</b><br>STRUCTURAL GRADE</div>
<h1>Structural Survey — <repo name></h1>
<p class="meta">Surveyed <date> · Surveyor: repo-vibe-check · Scope: <src dir> · <N> commits over <age></p>
<p><two or three sentences: the factors that drove the grade></p>
```

The grade letter gets the severity class (A/B = sound, C = monitor, D = advisory,
F = critical).

## Report structure

ALWAYS this exact section order, `<h2>` numbered headings, `<hr>` before the footer:

```
01  SITE OVERVIEW          vitals table + language table
02  LOAD-BEARING WALLS     1-yr churn table + 2-month worksite table
03  FOUNDATION CRACKS      bug-cluster table + the Danger Zone table
04  OCCUPANCY RECORDS      contributor table with GHOST flags, bus factor line
05  SETTLEMENT HISTORY     commits-per-quarter table with notes column
06  EMERGENCY REPAIRS      revert/hotfix list
07  DEFERRED MAINTENANCE   TODO register + lockfile staleness
08  SURVEYOR'S NOTES       written assessment, reading order, questions, caveats
FOOTER                     "Surveyed with repo-vibe-check" + timestamp
```

Sections with no data still appear, with the finding stating what the absence means —
an empty section is a finding, not a gap.

Each section opens with a finding line:

```html
<p><b class="advisory">[ADVISORY]</b> Primary load-bearing wall <code>payments/processor.rb</code>
shows 34 repairs against 61 modifications — repeated patching without renovation.</p>
```

## Table recipes

Numbers right-aligned via `class="num"`. Bars go in their own cell with
`class="bar"`, pasted verbatim from the data file.

- **§01 vitals:** two-column label/value table (age, commits, files, contributors,
  after-hours %, weekend %). Languages: `files | share | bar | ext`, top 8–12 rows.
- **§02 churn:** `# | changes | bar | path`, top 15. Files that also appear in the
  danger-zone join get `class="danger"` on the row and a `†` after the path with a
  one-line footnote. Then the 2-month table, top 8.
- **§03:** bug-cluster table `bug-fix hits | bar | path`, top 10. Then the Danger Zone
  table from the join in the data file: `path | changes (1yr) | bug-fix hits | assessment`,
  every row `class="danger"`, assessment a short phrase ("navigation core", "patched
  weekly"). This table is the centerpiece — the finding above it carries the verdict.
- **§04:** `# | name | commits | share | cumulative | status`, top 10 + the "+N others"
  row. Status column: `ACTIVE` or `<b class="critical">GHOST</b>`. Below the table one
  bold line: `BUS FACTOR: N` with severity class (1 = critical, 2 = advisory,
  3+ = sound) and a sentence of interpretation. Then the 6-month top-5 table.
- **§05:** `quarter | commits | bar | note`, full history from the quarterly data.
  Notes column is empty except: all-time peak, and any quarter starting a sustained
  (2+ quarter) drop of ≥40% — max 3 notes, e.g. `peak` or `−52%`.
- **§06:** total count, then `date | subject` table capped at 15 rows with a final
  `+N more` row if truncated. If 3+ events fall in a 2-week window, say so in the
  finding ("crisis period around <dates>").
- **§07:** TODO total + `markers | path` top-10 table; lockfile table `file | last touched`.

## Surveyor's Notes (§08) content requirements

This is where the skill earns its keep — synthesis the raw data can't do:

1. **Overall assessment** — 2–3 paragraphs, plain prose, referencing sections by number.
2. **Recommended reading order** — `<ol>` of the 5 files to read first, one line each
   on why (this serves the original purpose: knowing where to start).
3. **Questions for the team** — 3–5 pointed questions the data raises but can't answer.
4. **Caveats** — a `class="box"` div: squash merges compress authorship; absolute churn
   isn't normalized by file size; bug-grep depends on commit message discipline; grep
   keywords miss non-English messages. A survey that hides its limits isn't trustworthy.
