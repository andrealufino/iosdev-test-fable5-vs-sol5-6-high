#!/usr/bin/env python3
"""
extract_tokens.py - reproducible token-spend extractor for coding-agent sessions.

Reads LOCAL Claude Code and Codex CLI session logs and emits ONLY token-usage
numbers. It never copies prompts, file contents, system prompts, git branches,
rate-limit data or absolute paths, so the output is safe to publish.

Usage:
    python3 extract_tokens.py FOLDER [FOLDER ...] [options]

Each FOLDER is a project working directory in which you ran the agent. The
script finds every Claude Code and Codex session whose working directory
matches, aggregates token usage per session (broken down by model), and writes
token_usage.csv + token_usage.json to --out (default: current directory).

Options:
    --out DIR     output directory (default: .)
    --raw-ids     keep full session ids instead of hashing them
    --quiet       do not print the summary table

stdlib only. No dependencies, no network. Python 3.9+.
"""
from __future__ import annotations

import argparse
import csv
import json
import os
import sys
from hashlib import sha256
from pathlib import Path

CLAUDE_ROOT = Path.home() / ".claude" / "projects"
CODEX_ROOTS = [
    Path.home() / ".codex" / "sessions",
    Path.home() / ".codex" / "archived_sessions",
]

# Unified, cross-tool schema (see README for the accounting rationale):
#   input_fresh  - new input tokens the model saw for the first time
#   input_cached - input tokens served from cache (billed at a reduced rate)
#   output       - all output tokens (includes reasoning/thinking)
#   total        - input_fresh + input_cached + output
UNIFIED_FIELDS = ["input_fresh", "input_cached", "output", "total"]


def _hash_id(sid: str) -> str:
    return sha256(sid.encode()).hexdigest()[:12]


def _iter_jsonl(path: Path):
    with path.open(encoding="utf-8", errors="replace") as fh:
        for line in fh:
            line = line.strip()
            if not line:
                continue
            try:
                yield json.loads(line)
            except json.JSONDecodeError:
                continue


def _match(cwd: str, folder: str) -> bool:
    return bool(cwd) and os.path.abspath(cwd) == os.path.abspath(folder)


def _new_bucket():
    return {"input_fresh": 0, "input_cached": 0, "output": 0, "total": 0}


def _finalize(bucket):
    bucket["total"] = bucket["input_fresh"] + bucket["input_cached"] + bucket["output"]
    return bucket


# ----------------------------------------------------------------------------
# Claude Code:  ~/.claude/projects/<encoded-cwd>/<session-uuid>.jsonl
# usage lives on assistant records at message.usage; model at message.model.
#   input_fresh  = input_tokens + cache_creation_input_tokens
#   input_cached = cache_read_input_tokens
# ----------------------------------------------------------------------------
def _claude_candidate_dirs(folder: str):
    p = os.path.abspath(folder)
    names = {p.replace("/", "-"), p.replace("/", "-").replace(".", "-")}
    dirs = [CLAUDE_ROOT / n for n in names if (CLAUDE_ROOT / n).is_dir()]
    if dirs:
        return dirs
    # fallback: scan every project dir and verify by cwd
    return [d for d in CLAUDE_ROOT.glob("*") if d.is_dir()] if CLAUDE_ROOT.is_dir() else []


def collect_claude(folder: str):
    sessions = []
    for pdir in _claude_candidate_dirs(folder):
        for fp in sorted(pdir.glob("*.jsonl")):
            models, date, turns, cwd = {}, None, 0, None
            for o in _iter_jsonl(fp):
                if cwd is None and o.get("cwd"):
                    cwd = o["cwd"]
                if date is None and o.get("timestamp"):
                    date = str(o["timestamp"])[:10]
                msg = o.get("message") or {}
                u = msg.get("usage")
                if not u:
                    continue
                turns += 1
                m = msg.get("model") or "unknown"
                b = models.setdefault(m, _new_bucket())
                b["input_fresh"] += u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0)
                b["input_cached"] += u.get("cache_read_input_tokens", 0)
                b["output"] += u.get("output_tokens", 0)
            if not _match(cwd, folder) or not models:
                continue
            sessions.append(_pack("claude-code", folder, fp.stem, date, turns, models))
    return sessions


def _pack(tool, folder, session_id, date, turns, models):
    for b in models.values():
        _finalize(b)
    unified = _new_bucket()
    for b in models.values():
        for k in ("input_fresh", "input_cached", "output"):
            unified[k] += b[k]
    _finalize(unified)
    return {
        "tool": tool,
        "folder": os.path.basename(os.path.normpath(folder)),
        "session_id": session_id,
        "date": date,
        "turns": turns,
        "models": {m: b for m, b in sorted(models.items())},
        "unified": unified,
    }


# ----------------------------------------------------------------------------
# Codex:  ~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl  (+ archived_sessions)
# cwd at session_meta.payload.cwd; model at turn_context.payload.model;
# usage is the LAST payload.info.total_token_usage (cumulative, self-reported).
#   input_fresh  = input_tokens - cached_input_tokens
#   input_cached = cached_input_tokens
# ----------------------------------------------------------------------------
def _codex_meta_cwd(fp: Path):
    for o in _iter_jsonl(fp):
        if o.get("type") == "session_meta":
            return (o.get("payload") or {}).get("cwd")
    return None


def collect_codex(folder: str):
    sessions = []
    files = []
    for root in CODEX_ROOTS:
        if root.is_dir():
            files.extend(sorted(root.rglob("rollout-*.jsonl")))
    for fp in files:
        if not _match(_codex_meta_cwd(fp), folder):
            continue
        model, date, turns, last_total = "unknown", None, 0, None
        for o in _iter_jsonl(fp):
            if date is None and o.get("timestamp"):
                date = str(o["timestamp"])[:10]
            p = o.get("payload") or {}
            if o.get("type") == "turn_context" and p.get("model"):
                model = p["model"]
            if p.get("type") == "token_count":
                turns += 1
                tot = (p.get("info") or {}).get("total_token_usage")
                if tot:
                    last_total = tot
        if not last_total:
            continue
        cached = last_total.get("cached_input_tokens", 0)
        b = _new_bucket()
        b["input_fresh"] = last_total.get("input_tokens", 0) - cached
        b["input_cached"] = cached
        b["output"] = last_total.get("output_tokens", 0)
        sessions.append(_pack("codex", folder, fp.stem, date, turns, {model: b}))
    return sessions


def _sid(session_id: str, raw: bool) -> str:
    return session_id if raw else _hash_id(session_id)


def _rows(sessions, raw_ids):
    rows = []
    for s in sessions:
        u = s["unified"]
        rows.append({
            "tool": s["tool"],
            "folder": s["folder"],
            "model": ",".join(s["models"].keys()),
            "session": _sid(s["session_id"], raw_ids),
            "date": s["date"] or "",
            "turns": s["turns"],
            "input_fresh": u["input_fresh"],
            "input_cached": u["input_cached"],
            "output": u["output"],
            "total": u["total"],
        })
    rows.sort(key=lambda r: (r["folder"], r["tool"], r["model"]))
    return rows


def write_csv(rows, out_dir: Path):
    fp = out_dir / "token_usage.csv"
    cols = ["tool", "folder", "model", "session", "date", "turns",
            "input_fresh", "input_cached", "output", "total"]
    with fp.open("w", newline="", encoding="utf-8") as fh:
        w = csv.DictWriter(fh, fieldnames=cols)
        w.writeheader()
        w.writerows(rows)
    return fp


def write_json(sessions, rows, out_dir: Path, raw_ids):
    by_model = {}
    for s in sessions:
        for m, b in s["models"].items():
            agg = by_model.setdefault(m, _new_bucket())
            for k in ("input_fresh", "input_cached", "output"):
                agg[k] += b[k]
    for b in by_model.values():
        _finalize(b)
    payload = {
        "schema": UNIFIED_FIELDS,
        "note": "input_cached is billed at a reduced rate; totals across tools "
                "are comparable only on input_fresh + output.",
        "sessions": [{
            "tool": s["tool"], "folder": s["folder"],
            "session": _sid(s["session_id"], raw_ids), "date": s["date"],
            "turns": s["turns"], "models": s["models"], "unified": s["unified"],
        } for s in sessions],
        "totals_by_model": by_model,
    }
    fp = out_dir / "token_usage.json"
    fp.write_text(json.dumps(payload, indent=2), encoding="utf-8")
    return fp


def print_table(rows):
    if not rows:
        print("No matching sessions found.")
        return
    cols = ["tool", "model", "folder", "turns",
            "input_fresh", "input_cached", "output", "total"]
    headers = {c: c for c in cols}
    data = [headers] + [{c: (f"{r[c]:,}" if isinstance(r[c], int) else str(r[c]))
                         for c in cols} for r in rows]
    width = {c: max(len(row[c]) for row in data) for c in cols}
    for i, row in enumerate(data):
        line = "  ".join(row[c].rjust(width[c]) if c not in ("tool", "model", "folder")
                         else row[c].ljust(width[c]) for c in cols)
        print(line)
        if i == 0:
            print("-" * len(line))


def main(argv=None):
    ap = argparse.ArgumentParser(description="Extract token usage from local "
                                             "Claude Code / Codex session logs.")
    ap.add_argument("folders", nargs="+", help="project working directories")
    ap.add_argument("--out", default=".", help="output directory (default: .)")
    ap.add_argument("--raw-ids", action="store_true", help="keep full session ids")
    ap.add_argument("--quiet", action="store_true", help="suppress the table")
    args = ap.parse_args(argv)

    sessions = []
    for folder in args.folders:
        sessions += collect_claude(folder)
        sessions += collect_codex(folder)

    rows = _rows(sessions, args.raw_ids)
    out_dir = Path(args.out).expanduser().resolve()
    out_dir.mkdir(parents=True, exist_ok=True)
    csv_fp = write_csv(rows, out_dir)
    json_fp = write_json(sessions, rows, out_dir, args.raw_ids)

    if not args.quiet:
        print_table(rows)
        print()
    print(f"wrote {csv_fp}")
    print(f"wrote {json_fp}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
