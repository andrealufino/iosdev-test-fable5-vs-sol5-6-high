# Fable 5 vs GPT-5.6-sol — Repository Context

Version: 1.2.0  
Last edited: 2026-07-10

## Repository

This benchmark repository contains two independent SwiftUI implementations of
the same one-shot product brief:

- `iosdev-test-claude/`: Aperto, produced through Claude Code.
- `iosdev-test-codex/`: Patera, produced through Codex CLI.

Treat the projects as independent comparison subjects. Do not normalize their
code or documentation unless explicitly requested.

## Working Conventions

- Conversation is in Italian; code, comments, documentation, and commits are
  in English.
- Preserve unrelated user changes, especially the root `README.md`.
- Store dated cross-project audits in `docs/audit` using `yymmdd-title.md`,
  unless the user explicitly defines or relocates the deliverable path.
- Every maintained document includes a version and last-edited date.
- Comparative audits must separate observable evidence, interpretation, and
  recommendation, and state the evaluation criteria before selecting a
  preferred implementation.
- Use native Apple frameworks, `@Observable` domain state, environment
  injection, and no ViewModel or singleton patterns.
- For iOS work, follow the AML iOS core and quality standards: standard file
  headers, documentation on every method (including private ones), two-group
  alphabetized imports, `MARK` organization, structs by default, async/await
  concurrency, and custom `LocalizedError` types.

## Project Tooling

Both subprojects contain `.xcodebuildmcp`. Prefer XcodeBuildMCP for builds and
tests, and use the Apple Xcode Bridge only where its project-aware capabilities
add value.
