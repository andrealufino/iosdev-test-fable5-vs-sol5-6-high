# Aperto vs Patera — Codebase Comparison

Version: 1.0.0
Last edited: 2026-07-10

## Scope

A static comparison of the two iOS codebases produced from the same one-shot
brief:

- **Aperto** (`iosdev-test-claude/`) — built by Claude Fable 5 via Claude Code.
- **Patera** (`iosdev-test-codex/`) — built by GPT-5.6-sol via Codex CLI.

The review covers all production Swift, all tests, project configuration, and
technical documentation in both folders, plus the screenshots each run left in
its own repo. In addition, Patera was built and run on an iOS 26.5 simulator
to verify image delivery, and the ARTIC image CDN was probed directly with and
without the `Referer` header. Neither app was profiled or exhaustively
exercised beyond that.

## Verdict

**Aperto is the better codebase.** Not because of a different or smarter
macro-architecture — the two designs are nearly identical — but because Aperto
works where Patera demonstrably doesn't (image loading, the core of the
product, verified by running the app), contains failures at a finer
granularity, and proves its behavior with a test suite six times the size
covering the paths that actually break in production. Patera is leaner and
three of its ideas are genuinely better than Aperto's equivalents, but its
image-layer design cannot satisfy the CDN's requirements at all, and as a
delivered artifact it is incomplete where it matters most.

## Quantitative Overview

| measure                  | Aperto                          | Patera                     |
|--------------------------|---------------------------------|----------------------------|
| production Swift         | 2,739 lines, 23 files           | 1,636 lines, 19 files      |
| test Swift               | 878 lines, 7 files              | 230 lines, 1 file          |
| declared `@Test` cases   | 38                              | 6                          |
| runtime dependencies     | 0                               | 0                          |
| deployment target        | iOS 26.0, Swift 6               | iOS 26.0, Swift 6          |
| test framework           | Swift Testing                   | Swift Testing              |

Line counts include comments and blank lines.

## Where the Two Projects Converge

Given the same brief and near-identical repo conventions, both models
independently produced the same macro-architecture:

- Pure SwiftUI, two tabs (Discover + Saved), typed `NavigationStack`
  destinations.
- `@Observable` domain stores injected through the SwiftUI environment; no
  ViewModels, no singletons, no repository layer.
- A protocol seam over the Art Institute of Chicago API
  (`ArtworkProvider` / `ArtworkClientProtocol`) with a swappable implementation
  for previews and tests.
- JSON-file persistence for favorites (full artwork snapshots, offline-readable)
  and a discovery cache for offline fallback.
- Debounced search, infinite pagination, pull-to-refresh, explicit
  loading/empty/failed states, LQIP blurred placeholders, pinch-to-zoom viewer.
- Client-side re-filtering of `is_public_domain` on top of the server query.
- Swift Testing with deterministic suites that never hit the live API.
- The same documentation shape: README + ARCHITECTURE with an "alternatives
  considered and rejected" section, plus a DocC catalog with a data-flow
  article.

The overlap extends to store naming, error-type design (`LocalizedError` with
`errorDescription` + `recoverySuggestion`), and even both apps handling
stale-search races explicitly. Neither project over-engineered: both rejected
SwiftData, Combine, and third-party image loaders with stated reasons.

## Decisive Differences

### 1. Image delivery — the functional gap

The ARTIC image CDN rejects requests that lack a same-origin `Referer` header.
Aperto discovered this during its run, documented it
(`iosdev-test-claude/AGENTS.md`, "Quirks Worth Knowing"), and worked around it
with a custom image loader that sets the header
(`Aperto/Classes/UI/Components/ArtworkImageView.swift:118-121`), validates
responses, and layers dominant-color → LQIP → full image placeholders over a
two-tier cache (128 MB cost-bounded `NSCache` for decoded images + a 256 MB
shared `URLCache`).

Patera uses `AsyncImage`, which cannot set request headers. This is
**verified at runtime**, not inferred: building and running Patera on an iOS
26.5 simulator, every artwork — hero card and grid alike — remains stuck on
the blurred LQIP placeholder more than a minute after launch, matching the
screenshot Patera shipped in its own repo
(`iosdev-test-codex/docs/screenshots/discover.png`). Probing the CDN directly
confirms the mechanism: the same IIIF URL returns **403 without a `Referer`
header and 200 with it**. Aperto's screenshots show fully loaded images. For
an app whose purpose is displaying artworks, this is a defect on the primary
path — and one that cannot be fixed within Patera's design without replacing
its image component, since `AsyncImage` offers no way to satisfy the CDN's
contract.

### 2. Fault containment in decoding

Aperto decodes defensively: only `id` is required, every other field tolerates
missing/null/type-mismatched values (`lenientDecode`,
`Aperto/Classes/Models/Artwork.swift:190-205`), and `LossyDecodableArray`
drops individual malformed records with an anti-spin guard
(`ArticResponses.swift:103-118`). One bad record costs one record.

Patera's DTOs are permissive about optional metadata, but use standard array
decoding: one structurally malformed artwork fails the entire page. Its
required pagination/config envelope fields are similarly brittle. One bad
record costs the whole response.

### 3. Test depth

Aperto: 38 tests across 5 suites plus shared fixtures and a continuation-based
`RequestGate` that deterministically interleaves concurrent searches to prove
stale-response suppression (`ApertoTests/DiscoveryStoreTests.swift:93-117`).
Coverage includes HTTP 503 → typed error mapping, malformed-body decoding
failures, offline fallback, non-destructive failed refresh, pagination dedupe,
corrupt-favorites recovery, and HTML-entity stripping — exercised through an
injectable transport closure, so the provider's real execution path is tested.

Patera: 6 tests in one file. They are well built (inline JSON fixtures, an
`actor`-based sequenced client, temp-file storage per test) but cover request
construction, happy-path decoding, filtering, favorites persistence, and one
failed-refresh case. The live `ArtworkClient` transport path, pagination,
debounce, detail enrichment, and its stale-response guard are all untested —
gaps Patera's own docs acknowledge.

Both stale-search guards look correct on inspection (Aperto: generation
counter; Patera: request-ID + query double-check). Only Aperto's is proven by
a deterministic test.

### 4. API request policy

Aperto requests a minimal field set for list pages and a richer one only for
detail, and encodes the search index's 1,000-record window as a named constant
(`ArticArtworkProvider.deepestReachablePage`). Patera uses one full field list
for both search and detail (`Patera/Networking/ArtworkClient.swift:34,55,75`)
and trusts the reported page count with no backend-limit guard. Smaller browse
payloads and an explicit API-quirk guard are points to Aperto.

## Where Patera Is Better

Three of Patera's choices are superior to Aperto's equivalents and worth
stealing in any consolidation:

1. **DTO → domain normalization.** Patera decodes permissive DTOs
   (`ArtworkAPIModels.swift`) and emits a self-sufficient domain `Artwork` —
   HTML already sanitized, IIIF base URL embedded — so raw API representation
   never reaches views and a persisted artwork needs no external context.
   Aperto decodes API fields directly into its model, keeps raw
   `descriptionHTML` around, and must carry the IIIF base separately through
   pages, routes, and favorites.
2. **Generic persistence.** `JSONFileStorage<Value>` centralizes atomic writes,
   directory creation, and loading for both cache and favorites. Aperto
   duplicates file I/O across two purpose-specific implementations (whose
   differing failure policies are deliberate, but could sit on a shared
   primitive).
3. **Granular concurrency isolation.** Patera marks stores `@MainActor` and
   value/service boundaries `Sendable`, leaving the rest nonisolated. Aperto
   sets module-wide `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and then
   annotates every model `nonisolated` — a safe blanket that costs annotation
   noise and does main-actor JSON decoding (fine at 20 records per page, a
   conscious and documented tradeoff).

Patera also reaches the same feature shape with ~60% of the code, and its
documentation is honest about every gap listed above. These strengths are
real — but they are refinements at the edges, while the image layer is wrong
at the center.

## Aperto's Weaknesses

Aperto wins, but not flawlessly:

- **Its decisive component is itself untested.** The custom image loader —
  the `Referer` logic, HTTP validation, and `NSCache` layer that settle this
  comparison — has no direct test coverage, and neither does the HSL→HSB
  conversion in `Color+Aperto.swift`. The behavior is verified here by
  running the app, not by Aperto's own suite.
- **`friendlyMessage(for:)` doesn't earn its name**
  (`DiscoveryStore.swift:243-245`): it returns `error.localizedDescription`
  unchanged, so raw `URLError` and decoding text can reach users.
- **Neither project has UI tests**; both acknowledge it, but for a suite of
  38 tests the omission is more conspicuous than for one of 6.
- Its README references detail/viewer/saved screenshots that are marked TODO
  and not present — a small overstatement of the delivered docs.
- The module-wide `MainActor` default and per-model `nonisolated` annotations
  trade precision for safety (covered above); main-actor JSON decoding is
  fine at 20 records per page but would not scale.

None of these change the verdict; they bound it.

## Conclusion

The comparison separates cleanly into two questions.

**Which design is better on paper?** Aperto, though more narrowly than the
delivered result suggests. Patera keeps three genuinely better ideas —
normalization boundary, reusable persistence, more precise isolation — and
considerably less code for the same feature set. But choosing `AsyncImage` is
also a design decision, and it is one that structurally cannot meet the image
CDN's `Referer` requirement: no amount of polish elsewhere fixes a component
that cannot perform its function. A design that cannot work is not tied with
one that does.

**Which delivered codebase is better?** Aperto, clearly. It is the only one of
the two that displays images at all — the product's reason to exist — because
it caught and worked around a real-world CDN quirk during the run. It
degrades record-by-record instead of page-by-page on bad data, encodes the
backend's pagination limit, and backs its hardest behavior (concurrency,
failure handling, corrupt persistence) with 38 deterministic tests against
Patera's 6. Robustness that exists but isn't verified is a promise; Aperto
ships the receipts.

For this benchmark the second question is the one that counts: both models got
one autonomous shot, and the deliverable is the finished folder. **Aperto wins
on completeness and verification; Patera's leanness is real but bought partly
at the cost of an unshipped core feature and untested integration paths.**

The ideal codebase is neither: it is Aperto's provider, image pipeline, request
policy, and test suite over Patera's DTO normalization, generic storage, and
isolation style.

## Caveats

- One run per model — a data point, not a distribution.
- The image-loading defect was verified at runtime on 2026-07-10: Patera built
  and run on an iOS 26.5 simulator (all images stuck on LQIP placeholders 60+
  seconds after launch) and the CDN probed directly (HTTP 403 without
  `Referer`, 200 with). CDN behavior can change over time.
- Beyond that verification, static analysis only: no performance profiling, no
  UI testing of either app, no exhaustive bug hunt. Counts (lines, files,
  tests) were measured directly from the working tree.
