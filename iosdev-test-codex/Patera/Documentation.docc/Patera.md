# ``Patera``

@Metadata {
    @PageKind(article)
    @PageColor(purple)
}

Explore public-domain artworks through an offline-tolerant SwiftUI gallery.

## Overview

Patera is an independent, unofficial client for the Art Institute of Chicago public API. It composes an editorial discovery surface, accessible artwork detail, and a persistent saved collection without third-party runtime dependencies.

The app keeps mutable behavior in two environment-injected Observation stores:

- ``GalleryStore`` coordinates search, pagination, detail enrichment, failure recovery, and discovery caching.
- ``FavoritesStore`` owns deterministic favorite snapshots and persistence.

Networking is isolated behind ``ArtworkClientProtocol``. API records normalize into ``Artwork`` values before they reach the UI, including HTML sanitization, local public-domain validation, and IIIF image configuration.

## Topics

### Core model

- ``Artwork``
- ``ArtworkColor``

### State

- ``GalleryStore``
- ``GalleryPhase``
- ``FavoritesStore``

### Services

- ``ArtworkClientProtocol``
- ``ArtworkClient``
- ``ArtworkRequestFactory``
- ``JSONFileStorage``

### Articles

- <doc:DataFlow>

