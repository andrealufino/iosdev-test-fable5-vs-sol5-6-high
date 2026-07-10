# Fable 5 vs GPT-5.6-sol — one-shot iOS benchmark: token spend

Token-consumption comparison between **Claude Fable 5** (run via Claude Code)
and **GPT-5.6-sol** (run via Codex CLI) on the same autonomous, one-shot iOS app
implementation task. All figures are extracted from local session logs by
`extract_tokens.py`; see `README.md` for the extraction and the accounting model.

Scope: this report measures **token spend only**. It says nothing about the
correctness, quality, or completeness of the code each agent produced.

## Setup

- **Task:** a single self-contained prompt asking the agent to inspect the
  environment, implement a complete iOS app, build it, run the tests, fix
  failures, and leave the folder finished — in one autonomous run, no
  preference questions.
- **Contenders:** `claude-fable-5` through Claude Code; `gpt-5.6-sol` through
  Codex CLI (high reasoning).
- **One primary run per agent.** Short exploratory sessions in the same folders
  are excluded from the head-to-head (listed at the end).
- **Measurement:** per-session aggregation of the usage fields the agents
  write to disk, matched to the project folder by working directory.

## Results (primary runs)

| metric              | Fable 5 (Claude Code) | GPT-5.6-sol (Codex) | ratio  |
|---------------------|----------------------:|--------------------:|-------:|
| turns               |                   239 |                  71 |  3.4x  |
| input_fresh         |             1,479,941 |             410,795 |  3.6x  |
| input_cached        |            51,323,433 |           8,448,256 |  6.1x  |
| output              |               779,320 |              48,560 | 16.0x  |
| **total**           |        **53,582,694** |       **8,907,611** |  6.0x  |
| **input_fresh + output** | **2,259,261**    |         **459,355** |  4.9x  |

The comparable figure is **`input_fresh + output`** (see below). On that
measure Fable 5 spent roughly **4.9x** the tokens GPT-5.6-sol did for the same
task. The raw `total` (6.0x) is dominated by cached-input re-reads and
overstates the gap.

## Reading the numbers

`input_cached` is prompt-cache input, billed at a fraction of fresh input, and
it grows with turn count: every turn re-reads the entire (growing) context from
cache. Fable 5's 51.3M cached figure is a direct consequence of running 239
turns, not of doing 6x the work. Because Claude Code and Codex account for
cached input differently, `total` is **not** a fair cross-tool comparison — only
`input_fresh + output` is. Full derivation is in `README.md`.

## Observations

- **Output is the real divergence: ~16x** (779K vs 49K). Fable 5 generated far
  more text and did so across 239 turns; GPT-5.6-sol closed the task in 71 much
  denser turns. This is a style-of-work difference, not a quality verdict.
- **Fresh input tracks turn count** (3.6x vs 3.4x): both scale with how many
  round-trips the agent took, as expected.
- **Cache inflation is a Claude Code artefact of iteration.** More turns → more
  full-context cache reads. It is cheap per token, but it is the signal that the
  run was highly incremental rather than one-shot in practice.

## Other sessions detected (not benchmark runs)

Each contender was run exactly **once**, in its own folder. The extractor
matches every agent session by working directory, so it also picked up two short
Claude Code **SDK** calls — entrypoint `sdk-cli`, ~12s each, 2026-07-10 09:49 —
that generated commit messages for these folders (one per folder, both on
Fable 5, ~118K tokens combined). These are commit tooling, not benchmark
attempts, and are excluded from the head-to-head.

To isolate benchmark runs programmatically, keep only Claude Code sessions with
entrypoint `cli` (interactive) and drop `sdk-cli`.

## Caveats

- **Tokens are not money on a subscription.** On Claude Pro/Max or Codex
  Plus/Pro these are consumption figures, not billing. An API-list-price
  estimate can be layered on top if a monetary comparison is needed.
- **Codex usage is self-reported** — the last cumulative `total_token_usage`,
  cross-checked against the per-turn deltas (they match exactly here).
- **Claude Code retains local logs ~30 days** by default (`cleanupPeriodDays`).

## Reproduce

```sh
python3 extract_tokens.py <fable5-folder> <sol-folder> --out .
```

No credentials, no network, no data leaves the machine. Regenerate the CSV/JSON
and diff against this report.
