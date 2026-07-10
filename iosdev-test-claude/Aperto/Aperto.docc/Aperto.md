# ``Aperto``

Discover public-domain artworks from the Art Institute of Chicago.

## Overview

Aperto is a small SwiftUI app built around three experiences: a Discover feed
with a daily highlight and free-text search, an immersive artwork detail page,
and an offline-capable collection of saved artworks.

The app talks to the official [Art Institute of Chicago API](https://api.artic.edu/docs/)
and shows exclusively public-domain records. It is an independent project and
is not affiliated with or endorsed by the Art Institute of Chicago.

State is owned by two `@Observable` stores injected through the SwiftUI
environment: ``DiscoveryStore`` (feed, search, pagination, offline fallback)
and ``FavoritesStore`` (persisted snapshots of saved artworks). Networking is
abstracted behind the ``ArtworkProvider`` protocol, implemented for the live
service by ``ArticArtworkProvider``.

## Topics

### Essentials

- <doc:DataFlow>

### Domain Model

- ``Artwork``
- ``DominantColor``
- ``ArtworkPage``
- ``ArtworkDetail``
- ``FavoriteArtwork``

### Data Sources

- ``ArtworkProvider``
- ``ArticArtworkProvider``
- ``ArtworkProviderError``
- ``IIIFImage``

### State Stores

- ``DiscoveryStore``
- ``FavoritesStore``
- ``DiscoveryCache``
- ``DiscoverySnapshot``
