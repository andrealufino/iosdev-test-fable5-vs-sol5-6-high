# Fable 5 vs GPT-5.6-sol — one-shot iOS build

A head-to-head benchmark: the **same** one-shot iOS app specification, handed
once to two frontier models through their agent CLIs, each left to build the
whole thing autonomously — no follow-up questions, no human in the loop.

- **Claude Fable 5** via **Claude Code** → built the *Aperto* app
- **GPT-5.6-sol** (high reasoning) via **Codex CLI** → built the *Patera* app

This repo holds both finished projects, the exact prompt they were given, a
token-spend comparison, and a script that regenerates the numbers from local
agent logs so anyone can verify them.

## The task

A single self-contained brief (`01_ios_ai_benchmark_one_shot.md`): inspect the
environment and any repo conventions, make reasonable decisions, implement a
complete iOS app, build it, run the tests, fix failures, and leave the folder in
a finished state — in one autonomous run. No planning-only stops, no preference
questions. Same brief, same starting conditions, one run each.

## Result: token spend

Each model built a complete app. What differs sharply is how many tokens it took
to get there. Comparing on the fair cross-tool measure — fresh input plus output
(cached-input re-reads excluded, since the two agents account for them
differently):

| measure                   | Fable 5 (Claude Code) | GPT-5.6-sol (Codex) | ratio |
|---------------------------|----------------------:|--------------------:|------:|
| turns                     |                   239 |                  71 | 3.4x  |
| output tokens             |               779,320 |              48,560 | 16x   |
| fresh input + output      |             2,259,261 |             459,355 | 4.9x  |

Fable 5 spent roughly **5x** the tokens for the same task, most of it on the
output side (**16x** more), across 3–4x more turns — a far more verbose,
iterative working style. This is a cost-of-work comparison, **not** a verdict on
which app is better — for that, see the code comparison below.

Full breakdown, methodology, and caveats: **[`benchmark-report.md`](benchmark-report.md)**.

## Result: the code

Reading both codebases side by side, the headline is **convergence**: the two
models independently landed on nearly the same design — SwiftUI, `@Observable`
stores injected through the environment, a protocol seam over the same museum
API, JSON-file persistence, Swift Testing, even the same documentation shape.
The 5x token spend did not buy a different architecture.

It bought **completeness and verification within that architecture** — and
that decides the comparison. Aperto (Fable 5) discovered during its run that
the museum's image CDN rejects requests without a `Referer` header (verified:
HTTP 403 without it, 200 with) and shipped a custom loader to handle it;
Patera (GPT-5.6-sol) uses `AsyncImage`, which cannot set headers — running the
app confirms every artwork stays stuck on a blurred placeholder, a defect on
the app's primary path. Aperto also backs
its behavior with 38 deterministic tests to Patera's 6, and degrades
record-by-record instead of page-by-page on malformed API data. Patera's
design is leaner and stylistically cleaner in spots (DTO normalization,
generic persistence), but as a delivered one-shot artifact it is incomplete
where it matters most.

Full comparison — per-area analysis, where Patera wins, and the reasoning
behind the verdict: **[`claude-architectural-comparison.md`](claude-architectural-comparison.md)**.
An independent comparison of the same two codebases written by Codex is in
**[`codex-architectural-comparison.md`](codex-architectural-comparison.md)** —
the two audits reach the same verdict.

## What's in this repo

| path                             | what it is                                       |
|----------------------------------|--------------------------------------------------|
| `01_ios_ai_benchmark_one_shot.md`| the exact brief given to both models             |
| `iosdev-test-claude/`            | Fable 5's run (Claude Code) — the *Aperto* app   |
| `iosdev-test-codex/`             | GPT-5.6-sol's run (Codex) — the *Patera* app     |
| `benchmark-report.md`            | token-spend results, methodology, caveats        |
| `claude-architectural-comparison.md` | code comparison and verdict, written by Fable 5 |
| `codex-architectural-comparison.md`  | code comparison and verdict, written by GPT-5.6-sol |
| `extract_tokens.py`              | regenerates the numbers from local agent logs    |

Each app folder has its own `README.md` and `docs/` describing the architecture
each model chose.

## Reproducing the numbers

`extract_tokens.py` reads your **local** Claude Code and Codex session logs and
emits only token-usage figures — no prompts, no code, no paths — so its output
is safe to share. Stdlib only, no install, no network:

```sh
python3 extract_tokens.py iosdev-test-claude iosdev-test-codex --out .
```

It matches sessions by working directory and writes `token_usage.csv` /
`token_usage.json`. See the report for how the fresh/cached/output split is
derived per tool.

## Scope

The token numbers measure **token spend** only. The code comparison above is a
static read of both codebases — architecture, tests, documentation — not a
runtime or UX evaluation; neither app was benchmarked for performance or
reviewed for every bug. And on a Claude or Codex subscription these are
consumption figures, not a bill — tokens map to money only at pay-as-you-go API
rates.
