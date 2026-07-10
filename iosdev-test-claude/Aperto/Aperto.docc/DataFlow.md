# Data Flow

How artwork data travels from the museum API to the screen, and what happens
when the network fails.

## Overview

Aperto keeps a single, one-directional flow: views express intent to a store,
the store talks to an ``ArtworkProvider``, and SwiftUI re-renders from the
store's observable state. No view talks to the network directly.

## The Discover pipeline

1. `DiscoverView` appears and calls ``DiscoveryStore/loadInitialContent()``.
2. The store requests page 1 from ``ArticArtworkProvider``, which builds a
   `GET /artworks/search` request filtered server-side with
   `query[term][is_public_domain]=true` and a minimal `fields` list.
3. The response is decoded leniently: malformed records are dropped one by one
   (`LossyDecodableArray`), missing fields degrade to defaults, and the result
   is filtered client-side once more with `is_public_domain`.
4. The store publishes ``DiscoveryStore/artworks``, updates
   ``DiscoveryStore/phase``, and persists the page through ``DiscoveryCache``
   for future offline launches.

Search follows the same path with a debounced query. Two safety layers prevent
stale results: SwiftUI's `.task(id:)` cancels the previous request when the
query changes, and a generation counter inside the store discards responses
belonging to an older request that were already in flight.

## Detail enrichment

The feed intentionally carries only card-level fields. When a detail screen
opens, it renders the snapshot it received immediately, then calls
``DiscoveryStore/loadArtworkDetail(withID:)`` — a `GET /artworks/{id}` request
returning the full field set (description, medium, dimensions, and so on).
If enrichment fails, the snapshot remains on screen with a retry affordance.

## Images

Image URLs are never hardcoded: they are composed by ``IIIFImage`` from the
`config.iiif_url` value each API response carries, following the museum's
recommended `full/843,/0/default.jpg` sizing. Decoded images live in an
in-memory `NSCache`; HTTP-level caching relies on a generously sized shared
`URLCache`, which is also what lets previously seen images appear offline.

## Failure and offline behavior

- A failed refresh never destroys content that is already visible; the store
  keeps its artworks and exposes ``DiscoveryStore/refreshErrorMessage``.
- A failed first launch falls back to the ``DiscoverySnapshot`` saved by the
  last successful session and flags it via
  ``DiscoveryStore/isShowingCachedContent``.
- Saved artworks are full ``FavoriteArtwork`` snapshots persisted by
  ``FavoritesStore``, so the Saved tab works with no network at all.
