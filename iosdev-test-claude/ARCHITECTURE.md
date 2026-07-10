# Aperto — Architecture

> Version 1.0.0 — Last updated: 2026-07-10

## Boundaries and Why They Fit

Aperto is a two-screen-plus-detail app, so the architecture is deliberately
small: **views → observable stores → a provider protocol**. There is no
ViewModel layer, no router object, no repository-of-repositories. Each layer
exists because something concrete needs it:

- **`ArtworkProvider`** (protocol, `Classes/Services/ArtworkProvider.swift`)
  exists so stores can be tested with deterministic providers and previews can
  run without network. Its only live implementation is `ArticArtworkProvider`.
- **`DiscoveryStore` / `FavoritesStore`** (`@Observable` classes) exist because
  this state is shared across screens (tab badge-free, but detail toggles
  favorites shown in Discover cells) and must outlive view identity.
- **Views** own only ephemeral UI state (`@State`: search text, zoom scale,
  sheet presentation) per the view-persistent separation pattern.

Everything runs on the main actor (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`,
Swift 6 language mode). Network calls suspend rather than block, and payloads
are small (20 records/page), so decoding on the main actor is a measured
tradeoff, not an accident. Model types (`Artwork`, envelopes, snapshots) are
`nonisolated` so their `Codable` conformances stay usable from any context.

## Ownership and Dependency Injection

`ApertoApp` (`Classes/ApertoApp.swift`) is the single composition root. It
creates one `ArticArtworkProvider`, wires it into `DiscoveryStore` (together
with a `DiscoveryCache`), creates `FavoritesStore`, and injects both stores via
`.environment(...)`. Nothing else constructs stores or providers; previews
build their own graph in `Preview Content/PreviewData.swift`.

The detail screen reaches the provider through
`DiscoveryStore.loadArtworkDetail(withID:)` rather than a second environment
key — one injection path, one owner for "where artworks come from".

## Networking and Decoding

`ArticArtworkProvider` talks to `https://api.artic.edu/api/v1`:

- **Browse and search** both use `GET /artworks/search`, the only endpoint
  accepting the server-side filter `query[term][is_public_domain]=true`. The
  `fields` parameter requests only card-level fields (`listFields`).
- **Detail** uses `GET /artworks/{id}` with the full field set
  (`detailFields`). The feed stays light; the detail screen enriches its
  snapshot on arrival and keeps working if enrichment fails.
- Request construction lives in pure static functions (`searchRequest`,
  `detailRequest`) so tests can assert URLs without any networking.
- The HTTP exchange is a `Transport` closure (`(URLRequest) async throws ->
  (Data, URLResponse)`), defaulting to `URLSession.shared`. Tests inject a
  transport that captures the request and returns fixtures.

Decoding is deliberately lenient (`Classes/Models/`):

- `LossyDecodableArray` drops malformed records one by one instead of failing
  the page, with an explicit anti-spin guard.
- `Artwork.init(from:)` requires only `id`; every other field degrades to
  `nil` or a documented default via `lenientDecode`. Notably,
  `is_public_domain` defaults to **false**, so records with missing licensing
  data can never slip through. The provider filters client-side as well.
- API quirks are encoded as named constants: `deepestReachablePage` documents
  the search index's 1000-record window.

`ArtworkProviderError` is a `LocalizedError` with descriptions and recovery
suggestions; transport errors (`URLError`) pass through untouched so offline
detection and messages stay accurate.

## Images

`IIIFImage` (`Classes/Services/IIIFImage.swift`) composes
`{iiif_url}/{image_id}/full/{width},/0/default.jpg` from the `config.iiif_url`
of the originating response — the base URL is never hardcoded. Two widths:
843 (museum-recommended, detail/hero) and 400 (grid).

`ArtworkImageView` (`Classes/UI/Components/`) renders three layers: dominant
color → museum LQIP micro-preview → the fetched image. Decoded images live in
`ImageMemoryCache` (an `NSCache` costed by pixel bytes); HTTP caching uses the
enlarged shared `URLCache`. The image CDN's bot protection requires a
same-origin `Referer`, derived from the image URL itself.

## State, Search Cancellation, Pagination

`DiscoveryStore` models state explicitly:

- `phase`: `.loading` / `.content` / `.failed(message:)` — top-level screen
  state, never inferred from array emptiness.
- `isLoadingMore`, `hasMorePages`: pagination, driven by a footer that
  triggers `loadMoreContent()` when it appears; appended pages are deduped by
  id to keep ordering deterministic.
- `refreshErrorMessage`: non-destructive failures. A failed refresh or
  pagination keeps existing content and shows a banner — content is destroyed
  only when a *new* query replaces it.
- `isShowingCachedContent`: the offline banner flag.

Search uses two cooperating safety layers:

1. `DiscoverView` runs the debounce in `.task(id: searchText)`; SwiftUI
   cancels the previous task when the text changes, which cancels the in-flight
   `URLSession` call.
2. The store's **generation counter**: every full load bumps `generation` and
   captures it; results (and errors) for an older generation are discarded on
   arrival. This covers responses already past the cancellation point and is
   what `staleSearchSuppression` tests deterministically via a request gate.

Cancellation is recognized in both shapes (`CancellationError` and
`URLError.cancelled`) and never surfaces as a user-facing failure.

## Persistence and Offline

- **Favorites** (`FavoritesStore`): newest-first `[FavoriteArtwork]`, each a
  full `Artwork` snapshot plus the IIIF base URL captured at save time —
  favorites remain fully renderable offline and survive records vanishing from
  the API. Persisted to `Application Support/favorites.json` atomically on
  every mutation; array order is the persisted order (deterministic); adds are
  deduplicated by id. A corrupt file loads as empty and self-heals on the next
  save.
- **Discovery cache** (`DiscoveryCache`): one JSON file in Caches holding a
  `DiscoverySnapshot` (first browse page + IIIF base URL). Written after every
  successful browse load; read only when the initial load fails. Best-effort:
  all I/O errors are deliberately non-fatal (the cache is an enhancement).

## Navigation and Data Flow

Each tab owns a `NavigationStack` with a typed destination:
`navigationDestination(for: ArtworkRoute.self)`. `ArtworkRoute` carries the
artwork snapshot, the IIIF base URL valid in the originating context (live
store vs. favorite snapshot), and a matched-transition source id — cards and
the hero use `matchedTransitionSource` with `.navigationTransition(.zoom)`.

Data flows one way: views call store methods; stores mutate observable state;
SwiftUI re-renders. The detail screen is the only view with a private fetch
(`enrich()`), and even that goes through the store.

## Test Strategy

All tests are Swift Testing, deterministic, offline (`ApertoTests/`):

- **Request construction** — pure builders, asserted via `URLComponents`.
- **Provider behavior** — injected transport: captured request equality,
  public-domain filtering, pagination mapping, HTTP/decoding failures.
- **Decoding** — fixtures for complete, minimal, type-mismatched, and
  malformed payloads; encode/decode round trip guards persistence.
- **Stores** — temporary files per test; `RequestGate` (continuation-based)
  interleaves concurrent searches deterministically for the stale-response
  test; failed-refresh and offline-fallback scenarios are covered explicitly.

UI is exercised through previews and manual runs; store logic is where the
risk concentrates, so that is where the tests are.

## Alternatives Considered and Rejected

- **SwiftData for favorites** — a versioned schema and container for a single
  small array of value snapshots is more machinery than the feature needs; a
  JSON file with atomic writes is equally durable here and trivially testable.
- **A ViewModel per screen** — would duplicate store state and add a layer
  with no owner of its own; `@Observable` stores + `@State` cover both needs.
- **`AsyncImage`** — no decoded-image reuse and no way to add the Referer
  header the CDN requires; the custom view is ~100 lines and testable.
- **`NSAttributedString(html:)` for descriptions** — main-thread WebKit-backed
  parsing for a three-tag subset; a small regex stripper is proportionate and
  unit-tested.
- **Separate Debug/Release bundle ids, entitlements, and provisioning** (the
  usual personal-project setup) — omitted so the project builds with zero
  signing configuration, as the brief requires.
