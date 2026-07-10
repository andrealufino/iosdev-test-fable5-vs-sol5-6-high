# Patera Architecture

Version: 1.0.0  
Last edited: 2026-07-10

## Boundaries and rationale

Patera uses a small feature-oriented SwiftUI architecture. Two `@Observable`, `@MainActor` domain stores own mutable state; value types handle transport, normalization, requests, and persistence. This is enough separation to test high-risk behavior without introducing coordinators, repositories, ViewModels, or a dependency container that would duplicate SwiftUI's environment.

- `PateraApp` is the composition root. It creates and environment-injects `GalleryStore` and `FavoritesStore`.
- `RootView` owns tab and typed `NavigationStack` destinations.
- `GalleryStore` owns discovery query, phase, current records, pagination, request identity, and recoverable messages.
- `FavoritesStore` owns the complete deterministic saved collection.
- `ArtworkClientProtocol` is the async boundary used by production, previews, and tests.
- `ArtworkRequestFactory` owns URL paths, encoded parameters, filtering, and field selection.
- `ArtworkClient` owns URLSession I/O, HTTP validation, decoding, and domain filtering.
- `JSONFileStorage<Value>` owns atomic Codable file persistence without knowing gallery semantics.
- Views render store state and send intents. They do not own business state or perform network requests.

## State and dependency ownership

`PateraApp` retains each store for the app scene lifetime. Environment injection makes dependencies explicit at the view boundary and lets previews replace the client. The stores are classes because Observation coordinates multiple related mutable properties. All models, request builders, clients, and storage are structs unless reference semantics are necessary.

`Artwork` is the normalized persistence boundary. It includes the IIIF base URL delivered with its response, so saved and cached records can reconstruct image URLs without hidden configuration or another lookup. It also contains sanitized descriptions and accessible thumbnail alt text.

## Networking, decoding, and errors

`ArtworkRequestFactory.makeSearchRequest(query:page:)` sends page, limit, a precise field list, optional `q`, and `query[term][is_public_domain]=true`. `makeDetailRequest(id:)` uses the same field contract for `GET /artworks/{id}`.

`ArtworkSearchResponse` and `ArtworkDetailResponse` decode permissive `ArtworkDTO` values. Optional and null metadata remain optional; a missing title becomes “Untitled.” `normalizedPage()` filters `is_public_domain` again locally and attaches `config.iiif_url`. `String.plainTextFromHTML` inserts boundaries for block tags, strips remaining tags, decodes common entities, and normalizes whitespace before presentation. A failed high-resolution image uses the API's LQIP thumbnail as a blurred fallback; malformed records without either image source remain valid and render the explicit missing-image state.

`ArtworkClientError` separates invalid request, connection, server, unreadable response, and rights failures. Initial failures become `GalleryPhase.failed`. Refresh and pagination failures become `transientMessage` while the existing `.loaded` content remains intact.

## Caching and persistence

`GalleryStore` restores `discovery-cache.json` during initialization. It updates that cache only for unfiltered discovery content, preventing a narrow search from replacing useful offline launch data. Writes use `Data.write(options: .atomic)`. Cache failures do not discard freshly loaded content.

`FavoritesStore` stores `favorites.json` as a full `[Artwork]`. Insertion occurs at index zero, duplicate identifiers are ignored, removal matches identifiers, and detail enrichment updates a record in place. The array itself is the deterministic ordering source, so restoration does not depend on unstable timestamps. Persisting full snapshots keeps saved detail useful when a record is absent from current network results.

## Search, cancellation, and pagination

`GalleryStore.search(for:)` cancels its prior debounce task and waits 350 ms. Every replacement request receives a UUID in `activeRequestID`; results mutate state only when that UUID and the query snapshot are still current. This prevents slow prior searches from overwriting newer results even if underlying transport cancellation arrives late.

The first page replaces content and pagination metadata. `loadNextPage()` guards against concurrent calls, checks `currentPage < totalPages`, captures the query, and discards results after a query change. New page records are deduplicated by artwork identifier. The collection footer triggers load-more as it becomes visible.

## Navigation and view data flow

Both tabs use typed `navigationDestination(for: Artwork.self)`. Discovery and favorites pass an immediately useful artwork snapshot to `ArtworkDetailView`. The detail view renders it without waiting, then asks `GalleryStore.detailedArtwork(for:)` for richer current data. If successful, the visible discovery snapshot and any saved snapshot are updated. If it fails, the existing snapshot remains usable.

The detail image opens a full-screen `ArtworkImageViewer`; the save button sends a single toggle intent to `FavoritesStore`. No view writes files, constructs API URLs, or infers loading state.

## Test strategy

`PateraTests` exercises pure request and decoding types directly. Temporary JSON files verify favorite persistence without shared state. `SequencedArtworkClient`, an actor conforming to `ArtworkClientProtocol`, deterministically drives a successful initial load followed by a failed refresh to verify content retention. Tests never use the live API.

The next useful layer would be UI tests for search submission, pagination visibility, favorite swipe removal, Dynamic Type, and VoiceOver ordering.

## Alternatives considered and rejected

- ViewModels were rejected because the two domain stores already express state ownership and intents; wrapping them would add forwarding layers.
- A repository layer was rejected because there is one API and one proportionate cache policy. `GalleryStore` is the only coordinator that needs both.
- SwiftData was rejected for two small JSON documents with whole-value atomic updates. It would add schema and migration machinery without query requirements.
- Combine was rejected in favor of structured concurrency and explicit request identity.
- A third-party image loader was rejected to keep the project dependency-free. The tradeoff is less predictable offline image persistence.
- Loading detail before navigation was rejected because the search/favorite snapshot already supports immediate, offline-first rendering.
