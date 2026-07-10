# Aperto — Agent Context

> Version 1.0.0 — Last updated: 2026-07-10

## Project

Aperto is a SwiftUI iPhone app (iOS 26+, Swift 6, Xcode 26) for discovering
public-domain artworks from the Art Institute of Chicago API. Unofficial,
personal project. See `README.md` for product docs and `ARCHITECTURE.md` for
technical structure — keep both in sync with the code.

## Constraints

- **No third-party runtime dependencies** (benchmark constraint; overrides the
  usual AMLKit/AMLogger/SFSafeSymbols defaults). String-based SF Symbols.
- Single target + unit test target; no custom signing, entitlements, or
  Debug/Release bundle-id split — the project must build with zero setup.
- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`; model types are `nonisolated`
  and their `Codable` conformances are declared in `nonisolated extension`s.
- Tests are Swift Testing, deterministic, never hit the live API.

## Build & Test

Prefer XcodeBuildMCP (`build_sim`, `test_sim`, `build_run_sim`); defaults are
persisted in `.xcodebuildmcp/config.yaml` (scheme `Aperto`, iPhone 17 Pro).
Always build after changes and run the test suite before considering a task
complete.

## Quirks Worth Knowing

- The ARTIC image CDN rejects requests without a same-origin `Referer`
  header — `ArtworkImageView` derives it from the image URL.
- The search index caps result windows at 1000 records
  (`ArticArtworkProvider.deepestReachablePage`).
- `is_public_domain` defaults to `false` on decode; the provider also filters
  client-side. Never weaken either gate.
- Root-level `README.md`/`ARCHITECTURE.md` placement is a benchmark
  requirement; screenshots live in `docs/screenshots/`.
