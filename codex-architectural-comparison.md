# Aperto and Patera Architectural Comparison

Version: 1.1.0  
Last edited: 2026-07-10

## Scope

This static analysis compares the two iOS projects generated from the same
brief:

- **Aperto** in `iosdev-test-claude`, produced through Claude Code.
- **Patera** in `iosdev-test-codex`, produced through Codex CLI.

The review covers production Swift code, tests, Xcode configuration, and
technical documentation. It does not score visual design or runtime
performance. No implementation code was changed as part of this audit, and no
live API or UI validation was performed.

## Evaluation Method

The conclusion uses criteria derived from the shared implementation brief and
the repository's engineering rules:

1. **Architectural correctness:** observable domain state, environment
   injection, protocol-oriented boundaries, native frameworks, and no
   unnecessary ViewModel or singleton layer.
2. **Separation of concerns:** clarity between transport, domain state,
   persistence, navigation, and presentation.
3. **Operational robustness:** behavior under malformed data, cancellation,
   stale responses, network failures, corrupt persistence, and offline use.
4. **Testability and demonstrated verification:** quality of dependency seams
   and deterministic coverage of high-risk behavior.
5. **Maintainability:** incidental complexity, reuse of generic
   infrastructure, explicit state, and documentation quality.
6. **Resource policy:** network payload size, image rendition choice, and
   bounded caching.

Evidence is classified as follows:

- **Observed:** directly established by source code, project settings, or test
  declarations.
- **Documented:** stated by project documentation and consistent with the
  implementation, but not independently exercised in this audit.
- **Risk:** a consequence inferred from the implementation. Risks are not
  presented as confirmed runtime failures.

The assessment does not equate more code or more tests with better quality by
itself. Additional code is considered beneficial only when it implements or
verifies relevant behavior.

## Executive Summary

The projects converge on the same sound macro-architecture:

```text
SwiftUI views
    ↓ user intents / observed state
@Observable domain stores
    ↓ async protocol boundary
native URLSession client
    ↓
ARTIC API

Stores → atomic JSON persistence
```

Both avoid ViewModels and singletons, inject long-lived stores through the
SwiftUI environment, use typed navigation, adopt structured concurrency, keep
runtime dependencies at zero, and persist favorites plus discovery metadata as
JSON.

The meaningful difference is depth rather than architectural direction.
Aperto contains 2,739 production lines across 23 Swift files and 878 test lines
across 7 files. Patera contains 1,636 production lines across 19 Swift files
and 230 test lines in one file. The extra Aperto code implements identifiable
behaviors: defensive decoding, custom image loading and bounded caching,
explicit offline state, reduced list payloads, and deterministic concurrency
tests. Patera is leaner and has a cleaner DTO-to-domain normalization boundary
plus reusable generic JSON persistence, but more integration behavior depends
on platform defaults and remains untested.

Under the criteria above, **Aperto is the better codebase overall**. The reason
is not its size: it is better because it contains stronger failure containment,
a more appropriate image-delivery implementation for the documented CDN
behavior, and materially broader deterministic verification of state and
network boundaries. Patera is preferable in DTO normalization, generic
persistence, and granular concurrency isolation, but these advantages do not
offset the larger operational and verification gaps.

**Recommendation:** use Aperto as the production baseline and selectively
adopt Patera's DTO-to-domain normalization, generic JSON storage, and explicit
`Sendable` boundaries.

**Worst case:** adopting Patera unchanged could leave primary image delivery
incompatible with the CDN's documented header requirement and allow regressions
in stale search, pagination, offline fallback, corrupt persistence, or live
transport handling to escape the current suite. Adopting Aperto unchanged has a
lower operational risk but retains more code and some avoidable duplication.

## Quantitative Overview

| Measure | Aperto | Patera | Interpretation |
|---|---:|---:|---|
| Production Swift files | 23 | 19 | Both remain small; Aperto separates more responsibilities. |
| Production Swift lines | 2,739 | 1,636 | Aperto is about 67% larger. |
| Test Swift files | 7 | 1 | Aperto separates fixtures, support, and behavioral suites. |
| Test Swift lines | 878 | 230 | Aperto has about 3.8 times the test code. |
| Declared Swift tests | 38 | 6 | Aperto covers substantially more failure and concurrency paths. |
| Runtime packages | 0 | 0 | Both are native-only. |
| Deployment target | iOS 26.0 | iOS 26.0 | Equivalent. |
| Swift language mode | Swift 6 | Swift 6 | Equivalent language baseline. |

Line counts include comments and blank lines. Aperto's 38 declared tests are
the `@Test` occurrences in its suites; Patera declares 6.

These figures describe implementation and verification volume. They support
the comparison but are not used as a standalone quality score.

## Evidence-Based Decision Matrix

| Criterion | Aperto | Patera | Assessment |
|---|---|---|---|
| Core architecture | Views → observable stores → provider protocol | Views → observable stores → client protocol | Equivalent and policy-compliant. |
| Composition root | Full live graph assembled explicitly in `ApertoApp` | Stores use default live dependencies from initializers | Aperto is more explicit; both are injectable. |
| Transport/domain separation | API responses decode largely into domain `Artwork` | DTOs normalize into presentation and persistence `Artwork` | Patera has the cleaner boundary. |
| Concurrency model | Module-wide MainActor default with `nonisolated` data types | Explicit `@MainActor` stores and `Sendable` service/value boundaries | Patera is more granular; Aperto verifies stale-response behavior more deeply. |
| Malformed API data | Per-field leniency and lossy record arrays | Optional DTO fields with standard array decoding | Aperto contains failures to individual fields or records. |
| Search correctness | Cancellation plus generation guard, deterministically tested | Store debounce plus UUID/query guard, not directly tested | Both designs are valid; Aperto provides stronger evidence. |
| Offline state | Dedicated cache and explicit cached-content state | Generic storage restored during initialization | Aperto communicates provenance; Patera reuses infrastructure. |
| Favorites persistence | Purpose-specific snapshot with corrupt-file recovery tests | Generic storage of self-contained domain values | Patera is simpler; Aperto demonstrates more recovery behavior. |
| Image delivery | Custom request, CDN header, sized renditions, bounded decoded and HTTP caches | `AsyncImage`, one rendition, platform-default HTTP caching | Aperto is materially stronger for this API. |
| Navigation | Typed route carrying source context and transition identity | Domain value used directly as typed route | Both are type-safe; Patera is simpler, Aperto supports more context. |
| Tests | 38 tests across focused suites and support fixtures | 6 tests in one suite | Aperto verifies substantially more high-risk behavior. |
| Documentation | Dense symbol and failure-policy documentation | Concise boundary documentation with more undocumented helpers | Aperto better matches the AML documentation standard. |

The matrix intentionally does not assign arbitrary numerical weights. The
final judgment gives greater importance to correctness under failure and
demonstrated verification because those differences directly affect production
risk.

## Architectural Boundaries

### Composition Root and Dependency Injection

Both applications create two long-lived observable stores in the `App` entry
point and inject them with `.environment(...)`.

- Aperto constructs `ArticArtworkProvider`, `DiscoveryCache`,
  `DiscoveryStore`, and `FavoritesStore` explicitly in `ApertoApp.init()`.
- Patera initializes `GalleryStore()` and `FavoritesStore()` directly as
  `@State`; their default arguments construct the live client and file
  storage.

Aperto's composition root exposes the concrete production graph more clearly.
Patera is shorter, but default dependencies inside store initializers make the
graph less visible at the application boundary. Both remain testable because
the dependencies can be replaced through initializers.

Relevant sources:

- `iosdev-test-claude/Aperto/Classes/ApertoApp.swift`
- `iosdev-test-codex/Patera/App/PateraApp.swift`
- `iosdev-test-claude/Aperto/Classes/Services/DiscoveryStore.swift`
- `iosdev-test-codex/Patera/State/GalleryStore.swift`

### Domain State

Both use two `@Observable` reference types because discovery and favorites are
shared, multi-property domain state that must outlive individual views.

| Concern | Aperto | Patera |
|---|---|---|
| Discovery owner | `DiscoveryStore` | `GalleryStore` |
| Favorites owner | `FavoritesStore` | `FavoritesStore` |
| Top-level state | `loading`, `content`, `failed` plus orthogonal flags | `idle`, `loading`, `loaded`, `empty`, `failed` plus orthogonal flags |
| Search debounce owner | SwiftUI `.task(id:)` | Store-owned `Task` |
| Stale response guard | Integer generation | UUID request identity plus query snapshot |
| Refresh failure | Preserves content and exposes a retry banner | Preserves content and exposes a transient message |
| Offline state | Explicit `isShowingCachedContent` | Cached content inferred from restored data plus transient errors |

Aperto keeps debounce as ephemeral UI orchestration while the store owns
request validity. Patera moves debounce into domain state. Both are defensible;
the Patera store is easier to call from multiple UIs consistently, while the
Aperto split uses SwiftUI cancellation naturally and keeps typing cadence out
of the domain model.

Aperto's offline state is more expressive. A view can distinguish live content
from a cache fallback. Patera can restore and preserve cached records, but the
state model does not explicitly say that visible content is offline.

### Concurrency Isolation

Aperto sets `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` and
`SWIFT_APPROACHABLE_CONCURRENCY = YES` at target level. Models and Codable
conformances are explicitly `nonisolated`. This creates a strong app-wide
default but requires isolation annotations throughout data types.

Patera does not set target-wide default actor isolation. It marks the mutable
stores `@MainActor`, makes protocol and value boundaries `Sendable`, and leaves
models and clients nonisolated by default. This is more granular and makes
cross-actor intent clearer at type boundaries.

**Assessment:** Patera has the cleaner concurrency boundary. Aperto has the
safer blanket default for UI-heavy code, at the cost of annotation noise and a
broader implicit policy.

## Networking and Model Transformation

### Protocol Seam

Aperto defines `ArtworkProvider` and injects a transport closure into
`ArticArtworkProvider`. Tests can capture a complete `URLRequest`, return a
canned `URLResponse`, and verify HTTP and decoding failures without touching
the network.

Patera defines the `Sendable` `ArtworkClientProtocol`, separates request
construction into `ArtworkRequestFactory`, and injects a `URLSession` into
`ArtworkClient`. This is a clean production design, but its current tests cover
the request factory and DTO decoding rather than the client's HTTP execution
path.

**Assessment:** Patera has stronger formal concurrency semantics; Aperto has
the more practical transport-level test seam and proves more of the stack.

### API and Domain Models

The projects make opposite tradeoffs around normalization:

- Aperto decodes API fields directly into `Artwork`. It retains raw
  `descriptionHTML` and carries the response-specific IIIF base URL separately
  in `ArtworkPage`, `ArtworkDetail`, `DiscoverySnapshot`, and
  `FavoriteArtwork`.
- Patera decodes `ArtworkDTO`, sanitizes and normalizes it, and emits a domain
  `Artwork` that contains plain description text and its IIIF base URL.

Patera's boundary is cleaner: raw API representation does not leak into views,
and a persisted `Artwork` is self-sufficient. Aperto's split keeps API
configuration contextual instead of duplicating it in every collection item,
but route and favorite wrappers must carry that context correctly.

### Defensive Decoding

Aperto is significantly more tolerant of inconsistent API data:

- only `id` is required;
- every other field tolerates missing, null, or type-mismatched values;
- missing `is_public_domain` defaults to `false`;
- `LossyDecodableArray` drops individual malformed records;
- malformed pagination disables further paging rather than failing the page.

Patera makes most metadata optional and normalizes missing titles, but standard
array decoding means one structurally malformed artwork can fail the entire
response. Its required response configuration and pagination fields also make
the envelope less tolerant.

This is not just additional abstraction: it changes failure containment from
page-level to record-level in Aperto.

### Request Policy

Aperto requests a small field set for list pages and a larger set only for
detail. Patera uses one full field list for both search and detail. Aperto
therefore transfers less metadata while browsing and explicitly caps paging at
the API search index's 1,000-record window. Patera relies on the reported total
page count and does not encode that backend limit.

## Persistence and Offline Behavior

Patera has the better reusable primitive: `JSONFileStorage<Value>` centralizes
directory creation, sorted-key encoding, atomic writes, and loading for both
gallery cache and favorites. Errors are surfaced into observable messages.

Aperto uses two purpose-specific persistence implementations:

- `DiscoveryCache` is a best-effort cache in the system Caches directory.
- `FavoritesStore` writes directly to Application Support.

This duplicates some file I/O, but encodes different failure policies clearly:
cache failures are deliberately invisible, while favorites recover a corrupt
file as an empty collection. Aperto also stores `savedAt` in a dedicated
`FavoriteArtwork`; Patera treats array position as the only ordering source.
Both persist full artwork snapshots and retain deterministic newest-first
ordering.

The discovery cache semantics also differ:

- Aperto stores only the first unfiltered browse page and uses it only after an
  initial request fails.
- Patera restores the cached unfiltered collection during store initialization
  and can persist the accumulated paginated collection.

Patera offers more content immediately at launch. Aperto has a stricter cache
contract and an explicit signal that fallback content is being shown.

## Navigation and View Responsibilities

Both use `NavigationStack` with typed destinations and pass an immediately
renderable artwork snapshot into detail.

Aperto defines `ArtworkRoute`, which bundles artwork, IIIF context, and matched
transition identity. Each feature view owns its navigation stack. This supports
source-aware zoom transitions but couples navigation payloads to presentation
details.

Patera uses `Artwork` itself as the route value and centralizes both tab stacks
in `RootView`. This is simpler and keeps routes domain-focused, but cannot carry
origin-specific transition data without another route type.

In both projects the detail view requests richer metadata through the discovery
store rather than accessing the network directly. Views keep only transient UI
state such as viewer presentation and zoom scale.

## Image Architecture

This is the largest operational difference.

Aperto implements a custom image loader that:

- builds IIIF URLs at thumbnail or standard widths;
- adds a same-origin `Referer` header required by the CDN behavior observed and
  documented in the project;
- validates HTTP responses and image decoding;
- layers dominant color and LQIP placeholders;
- uses a 128 MB cost-bounded `NSCache` for decoded images;
- configures a shared `URLCache` with 32 MB memory and 256 MB disk capacity;
- handles cancellation and Reduce Motion explicitly.

Patera uses `AsyncImage`, one 843-pixel rendition for all contexts, an LQIP
fallback, and the platform's default URL cache. It is much smaller, but cannot
set the custom `Referer` header and has no decoded-image cache or separate grid
rendition.

**Risk:** if the CDN still rejects headerless requests as Aperto documents,
Patera's primary images can fail and remain on the LQIP or missing-image state.
This audit did not perform a live runtime verification, so this is a
high-confidence static integration risk rather than a confirmed runtime defect.

## Test Architecture

Aperto organizes deterministic Swift Testing suites around architectural
boundaries:

- request construction and provider behavior;
- complete, partial, type-mismatched, and malformed decoding;
- IIIF URL construction;
- favorites mutation, ordering, persistence, removal, and corrupt-file
  recovery;
- initial load, offline fallback, failed refresh, pagination deduplication, and
  clearing search;
- stale response suppression using a continuation-based request gate.

Patera covers request construction, representative decoding, public-domain
filtering, IIIF URL construction, favorites persistence, and retained content
after refresh failure. Its actor-backed sequenced client is a good deterministic
test double, but the suite does not currently cover stale search ordering,
pagination, initial offline restoration, corrupt files, detail enrichment,
HTTP status mapping, or transport failures.

The difference is architectural confidence, not merely test quantity. Aperto
tests the boundaries where cancellation, response ordering, and partial remote
data can invalidate store state.

## Documentation and Repository Structure

Both projects include a README, architecture document, DocC catalog, and
screenshots. Patera follows the requested `docs/codebase` structure for its API
contract, while both projects keep `ARCHITECTURE.md` at project root. Aperto
explicitly documents that root placement as a benchmark constraint.

Aperto's source documentation is much denser and consistently explains method
contracts and failure behavior. Patera is concise and documents its important
boundaries, but several private computed properties and helpers do not meet the
AML requirement that every method or member behavior be documented.

## Strengths by Project

### Aperto

- Better fault containment for malformed remote data.
- Stronger image delivery and bounded caching strategy.
- More explicit offline and non-destructive failure states.
- Smaller browse payloads and a documented backend pagination cap.
- Deep deterministic coverage of concurrency and persistence behavior.
- More explicit production composition at the app boundary.

### Patera

- Cleaner DTO-to-domain normalization; raw HTML does not reach presentation.
- Self-contained persistable `Artwork` values with IIIF context.
- Reusable generic JSON persistence instead of duplicated file I/O.
- Granular `@MainActor` and `Sendable` boundaries without target-wide implicit
  isolation.
- Simpler typed navigation using the domain model directly.
- Considerably smaller codebase while retaining the same feature-level shape.

## Recommended Consolidated Direction

For a single maintainable production architecture:

1. Start from Aperto's provider, store state model, image pipeline, request
   policy, and test suite.
2. Introduce Patera's explicit DTO-to-domain normalization so raw API HTML and
   transport naming do not enter presentation models.
3. Adapt Patera's `JSONFileStorage<Value>` behind small semantic cache and
   favorites wrappers, retaining distinct failure policies.
4. Keep Patera's explicit `@MainActor` stores and `Sendable` service/value
   boundaries; avoid relying on module-wide actor isolation where unnecessary.
5. Keep a dedicated route type only where transition or origin context is
   actually required.

This combination keeps Aperto's robustness without preserving all of its
incidental complexity.

## Conclusion: Aperto Is the Better Codebase Overall

Architecturally, neither project takes a fundamentally different approach. The
shared constraints led both to a proportionate SwiftUI design with observable
domain state, environment injection, protocol-based networking, typed
navigation, and JSON persistence. Both satisfy the principal architectural
requirements.

Patera is better in three specific areas:

- DTO-to-domain normalization prevents transport details and raw HTML from
  leaking into presentation.
- `JSONFileStorage<Value>` removes duplicated persistence mechanics.
- Explicit `@MainActor` and `Sendable` annotations form a more granular
  concurrency boundary than module-wide default isolation.

Aperto is better in the areas carrying the highest production risk:

- malformed remote data is contained at field or record level rather than
  invalidating a complete page;
- stale responses, offline fallback, refresh preservation, pagination,
  corrupt persistence, HTTP failures, and decoding failures receive direct
  deterministic coverage;
- the image pipeline implements the documented CDN header requirement, uses
  context-appropriate renditions, validates responses, and bounds both decoded
  and HTTP caching;
- discovery state distinguishes cached from live content and models recovery
  behavior explicitly;
- list requests transfer only the fields needed by collection views and encode
  the backend's pagination ceiling.

Therefore, **Aperto is the objectively stronger implementation for the stated
goal of a complete, maintainable application**. Its advantage comes from
observable behavior and verification, not from having more files or lines.
Patera's smaller implementation would be preferable only if minimizing code
volume were valued above failure resilience and regression confidence; that is
not the priority established by the repository's engineering rules.

The recommended production direction is to retain Aperto as the baseline while
adopting Patera's DTO normalization, generic JSON storage, and explicit
concurrency boundaries. This keeps the stronger operational behavior and test
evidence while removing avoidable coupling and persistence duplication.

The worst-case trade-off is asymmetric: choosing Patera unchanged risks an
image integration incompatibility and leaves several asynchronous and recovery
paths without regression protection. Choosing Aperto unchanged risks higher
maintenance cost from additional code and duplicated persistence mechanics,
but it presents the lower correctness and operational risk.
