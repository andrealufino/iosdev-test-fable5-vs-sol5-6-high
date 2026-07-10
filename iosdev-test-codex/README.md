# Patera

Version: 1.0.0  
Last edited: 2026-07-10

Patera is an independent iPhone gallery for discovering public-domain artworks from the Art Institute of Chicago. Its visual idea is an editorial “encounter”: one prominent artwork sets the color and tone, followed by a quiet, browsable collection. Patera is not an official Art Institute of Chicago product.

## Features

- Featured artwork and adaptive two-column discovery collection
- Free-text search with debounce and stale-response suppression
- Incremental pagination, pull to refresh, retry, and retained content after refresh failures
- Immersive detail reading, safe plain-text descriptions, and full-screen image viewing
- Persistent favorites containing complete offline-readable artwork snapshots
- Lightweight metadata cache for offline launch after a successful discovery session
- Intentional loading, empty, failure, missing-image, and pagination states
- Light/dark appearance, Dynamic Type, Reduce Motion, and VoiceOver support

## Screenshots

![Patera discovery screen](docs/screenshots/discover.png)

The screenshot was generated on iPhone 17 Pro / iOS 26.5. Add detail and saved-state screenshots before App Store submission.

## Requirements and run instructions

- Xcode 26.5 or later
- iOS 26.0 or later
- No API key, account, package resolution, or project generator

1. Open `Patera.xcodeproj` in Xcode.
2. Select the `Patera` scheme and an iPhone simulator running iOS 26.
3. Run with Command-R.

Command-line build:

```sh
xcodebuild -project Patera.xcodeproj -scheme Patera -destination 'generic/platform=iOS Simulator' build
```

Tests:

```sh
xcodebuild -project Patera.xcodeproj -scheme Patera -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

## Project structure

```text
Patera/
  App/                 Composition root and tab navigation
  Models/              Domain and permissive API models
  Networking/          Request construction and URLSession client
  Persistence/         Generic atomic JSON storage
  State/               @Observable gallery and favorites domain state
  Support/             Focused transformations and preview data
  Views/               Discovery, detail, favorites, and components
  Documentation.docc/  Landing page and data-flow article
PateraTests/            Deterministic unit and state tests
```

## Architecture and data flow

`PateraApp` creates `GalleryStore` and `FavoritesStore` and injects them through SwiftUI's environment. Views render their state and send user intents directly to these domain stores; there are no ViewModels or global app singletons. `GalleryStore` coordinates `ArtworkClientProtocol`, request identity, pagination, search debounce, and `JSONFileStorage`. `FavoritesStore` owns a stable newest-first array and atomically persists full `Artwork` values.

See [ARCHITECTURE.md](ARCHITECTURE.md) for the detailed boundaries and rejected alternatives.

## API, images, attribution, and rights

The app uses the official [Art Institute of Chicago API](https://api.artic.edu/docs/) at `https://api.artic.edu/api/v1`:

- `GET /artworks/search` for discovery, filtering with `query[term][is_public_domain]=true`
- `GET /artworks/{id}` to enrich detail content
- a precise `fields` list to reduce payload size

The client also filters `is_public_domain` locally as a defense against unexpected responses. Image URLs are never based on a hardcoded image host: `ArtworkDTO` combines each `image_id` with the response's `config.iiif_url` and the museum-recommended `full/843,/0/default.jpg` path. API descriptions are converted from HTML to readable text before reaching views. Artwork data attribution is shown in detail, and Patera clearly identifies itself as unofficial.

## Persistence and caching

The most recent unfiltered discovery collection is stored in Application Support as atomically written JSON. It becomes initial content on a later offline launch and is not erased by a failed refresh. Search results are not cached over discovery content. Favorites are stored separately as full artwork snapshots, preventing duplicates by identifier and retaining newest-first order across launches. Remote images use platform URL loading behavior; Patera does not implement a separate image database. When an 843 px image cannot load, the API's tiny `thumbnail.lqip` becomes a blurred visual fallback instead of replacing the artwork with an error symbol.

## Accessibility

Layouts collapse to one column at accessibility Dynamic Type sizes. Artwork images use API alt text when available and meaningful generated labels otherwise. Navigation links, image viewer actions, retry controls, and save actions expose useful labels and hints. Text uses semantic styles and colors; dominant artwork color appears only behind a high-contrast white treatment. Decorative motion is omitted when Reduce Motion is enabled.

## Test coverage

The deterministic suite covers request path/query encoding, field selection, public-domain filtering, complete and incomplete decoding, safe HTML conversion, IIIF URL composition, favorite insertion/removal/deduplication/order/persistence, and retention of visible content after failed refresh.

## Tradeoffs, limitations, and next steps

- The lightweight cache stores metadata, while offline image availability depends on the system URL cache. A bounded dedicated image cache would improve predictable offline media at the cost of storage policy and eviction complexity.
- Search uses the API's relevance order; Patera does not add sorting or filters beyond public-domain eligibility.
- The full-screen viewer provides pinch magnification but intentionally avoids a more complex tiled-image pipeline.
- Localization is not included in this small first release; all user-facing strings are English.
- Next steps: add UI tests, localization, cache-age policy, and generated App Store-ready screenshots and iconography.
