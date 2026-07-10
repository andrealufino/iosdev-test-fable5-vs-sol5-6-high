# agent-token-spend

Reproducible token-spend extractor for coding-agent sessions (Claude Code and
Codex CLI). It reads your **local** session logs and produces publishable
token-usage numbers — nothing else.

The point: benchmark numbers you can share are only credible if anyone can
regenerate them from their own logs. This tool extracts *just* the usage
figures so the output is safe to commit to a public repo.

## What it does NOT include

By design the output contains **no** prompts, **no** file contents, **no**
system/base instructions, **no** git branches, **no** rate-limit data and
**no** absolute paths. Folder names are reduced to their basename and session
ids are SHA-256 hashed (use `--raw-ids` to keep them). Everything the agent
read, wrote or was told stays on your machine.

## Usage

```sh
python3 extract_tokens.py <folder> [<folder> ...] [--out DIR] [--raw-ids] [--quiet]
```

`<folder>` is a project working directory in which you ran the agent. The
script finds every Claude Code and Codex session whose working directory
matches, then writes `token_usage.csv` and `token_usage.json` to `--out`
(default: current directory). Stdlib only — no install, no network, Python 3.9+.

## The accounting model (read this before comparing tools)

The two agents count input tokens differently, so a naive "total" is **not**
comparable. This tool normalises everything into three fields:

| field          | meaning                                             |
|----------------|-----------------------------------------------------|
| `input_fresh`  | new input tokens the model saw for the first time   |
| `input_cached` | input tokens served from prompt cache (billed less) |
| `output`       | all output tokens (includes reasoning/thinking)     |
| `total`        | `input_fresh + input_cached + output`               |

Derivation per tool:

- **Claude Code** (`message.usage`): `input_fresh = input_tokens +
  cache_creation_input_tokens`, `input_cached = cache_read_input_tokens`,
  `output = output_tokens`.
- **Codex** (last `total_token_usage`): `input_fresh = input_tokens -
  cached_input_tokens`, `input_cached = cached_input_tokens`, `output =
  output_tokens`.

`input_cached` is billed at a fraction of the fresh rate and balloons with the
number of turns (every turn re-reads the growing context from cache). A long,
iterative session shows a huge `input_cached` without doing proportionally more
work. **Compare tools on `input_fresh + output`, not on `total`.**

## How sessions are discovered

Matching is by working directory, read from the logs themselves (not by
guessing encoded paths):

- Claude Code: `~/.claude/projects/*/*.jsonl`, matched on the `cwd` field.
- Codex: `~/.codex/sessions/**/rollout-*.jsonl` and `~/.codex/archived_sessions`,
  matched on `session_meta.payload.cwd`.

One session = one `.jsonl` file. Short exploratory sessions in the same folder
show up as their own rows, so you can spot and exclude noise before comparing.

## Limitations

- **Tokens are not money on a subscription.** On Claude Pro/Max or Codex
  Plus/Pro these figures are consumption, not billing. Multiply by API list
  prices only for a "what would this have cost pay-as-you-go" estimate.
- **Claude Code keeps local logs ~30 days** by default (`cleanupPeriodDays`).
  Raise it *before* you need old sessions; purged logs are gone.
- **Codex usage is self-reported.** We take the last cumulative
  `total_token_usage`; it matches the per-turn deltas summed, but it is the
  client's own count, not an OpenAI billing record.

## Reproduce

Clone, run against your own project folders, diff the CSV. No credentials, no
network calls, no data leaves your machine.
