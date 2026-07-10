# Data Flow and Offline Behavior

Version: 1.0.0  
Last edited: 2026-07-10

Understand how a user intent becomes normalized, retained artwork content.

## Discovery flow

`DiscoverView` calls ``GalleryStore/loadInitialContent()`` on first presentation. The store asks ``ArtworkClientProtocol/fetchArtworks(query:page:)`` for page one. ``ArtworkClient`` uses ``ArtworkRequestFactory`` to select only required fields and sends both the API public-domain filter and an optional search query.

The decoded envelope converts permissive API records to ``Artwork`` values. This normalization removes non-public-domain records, strips markup, tolerates absent metadata, and combines each `image_id` with the response's `config.iiif_url`. The store then publishes an explicit ``GalleryPhase`` and writes unfiltered discovery content using ``JSONFileStorage``.

## Search and stale results

Each query change cancels the previous debounce task. After 350 milliseconds, the store starts a replacement request with a unique identity. A response may update state only while its identity and query still match. This second check is important because cancellation cannot guarantee that every transport finishes in order.

Pagination captures the same query and rejects a page delivered after the query changes. It also deduplicates identifiers before appending.

## Offline retention

On launch, ``GalleryStore`` reads its last unfiltered page before making a request. A refresh error keeps those records visible and presents a recoverable banner. Search results never replace the offline discovery cache.

``FavoritesStore`` persists full ``Artwork`` snapshots, not identifiers. Saved titles, creators, dates, descriptions, image configuration, and metadata therefore remain readable even when the API is unavailable or the current search no longer contains the work.

## Detail enrichment

`ArtworkDetailView` opens immediately with its search or favorite snapshot, then requests the current detail endpoint. Successful detail data replaces the matching discovery record and saved snapshot without changing favorite order. Failure is intentionally non-destructive: the existing value stays on screen.

