# Aperto

> Version 1.0.0 — Last updated: 2026-07-10

**Aperto** (Italian for *open*) is a small, deliberately designed iPhone app for
discovering public-domain artworks from the Art Institute of Chicago. It is an
independent project and is **not** an official Art Institute of Chicago product.

The design leans on an editorial, gallery-catalog feel: serif artwork titles,
small-caps section headers, a daily rotating highlight, and each artwork's own
dominant color used as ambient decoration behind its image.

## Features

- **Discover** — a daily highlighted artwork plus a browsable, endlessly
  paginated grid of the public-domain collection, with pull to refresh.
- **Search** — debounced free-text search over artists, titles, and places,
  with stale-response suppression.
- **Artwork detail** — immersive page with a high-quality image, attribution,
  metadata, cleaned-up description, and a full-screen zoomable viewer.
- **Saved** — favorites persisted as full snapshots, so they stay browsable
  offline and survive artworks disappearing from API responses.
- **Offline launch** — the last successful browse page is cached and restored
  with a clear "you're offline" notice.

## Screenshots

| Discover (light) | Discover (dark) |
| :--: | :--: |
| ![Discover, light appearance](docs/screenshots/discover-light.jpg) | ![Discover, dark appearance](docs/screenshots/discover-dark.jpg) |

*Detail, full-screen viewer, and Saved screens can be explored by running the
app; adding those captures here is a nice follow-up.*

## Requirements

- Xcode 26.0 or later (built and verified with Xcode 26.5, Swift 6.3).
- iOS 26.0+ simulator or device (iPhone).
- No API keys, accounts, or configuration: the ARTIC API is public.

## Build & Run

Open `Aperto.xcodeproj` in Xcode, select the **Aperto** scheme and an iPhone
simulator, then Run. From the command line:

```sh
xcodebuild -project Aperto.xcodeproj -scheme Aperto \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Testing

The suite is deterministic and never touches the live API (canned transports,
stub providers, temporary files):

```sh
xcodebuild -project Aperto.xcodeproj -scheme Aperto \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
```

Covered: request construction and query encoding, public-domain filtering,
lenient decoding of complete/partial/malformed payloads, IIIF URL composition,
favorites (insert, remove, dedupe, ordering, persistence, corrupt-file
recovery), stale search suppression, offline fallback, and content preservation
after a failed refresh.

## Project Structure

```
Aperto.xcodeproj/          Xcode project (filesystem-synchronized groups)
Aperto/
├── Classes/
│   ├── ApertoApp.swift    Entry point and composition root
│   ├── Models/            Artwork, API envelopes, favorites snapshot
│   ├── Services/          Provider protocol + ARTIC client, stores, cache, IIIF
│   ├── Extensions/        HTML-to-plain-text stripping
│   └── UI/                Discover, Detail, Favorites, shared components
├── Assets.xcassets/       App icon, accent color
├── Preview Content/       Sample data and stores for SwiftUI previews
└── Aperto.docc/           DocC catalog (landing page + Data Flow article)
ApertoTests/               Swift Testing suite + fixtures and test support
docs/screenshots/          Images referenced by this README
```

## Architecture at a Glance

Two `@Observable` stores injected via the SwiftUI environment — no ViewModel
layer, no singletons:

- `DiscoveryStore` owns the feed: phase (`loading`/`content`/`failed`), active
  query, pagination, offline fallback, and stale-response suppression via a
  generation counter.
- `FavoritesStore` owns saved artworks: newest-first array of full snapshots,
  persisted atomically to JSON on every mutation.

Networking sits behind the `ArtworkProvider` protocol; the live client
(`ArticArtworkProvider`) has an injectable transport closure, which is how
tests capture requests and serve canned responses. See
[ARCHITECTURE.md](ARCHITECTURE.md) for the full picture and the DocC catalog
(Product → Build Documentation) for symbol-level docs.

## API Usage & Attribution

- Data comes from the official, key-less [ARTIC API](https://api.artic.edu/docs/):
  `GET /artworks/search` for browse/search (it is the only endpoint that can
  filter `is_public_domain` server-side) and `GET /artworks/{id}` for details.
- Only the fields the UI renders are requested via the `fields` parameter.
- Records are filtered to public domain both server-side and client-side.
- Image URLs are composed from the `config.iiif_url` value returned by every
  response — never hardcoded — using the museum's recommended sizing
  (`{iiif_url}/{image_id}/full/843,/0/default.jpg`, width 400 for grid cells).
- **CDN quirk**: the image host rejects requests without a same-origin
  `Referer` header (bot protection); the app derives that header from the image
  URL itself.
- Artwork data is CC0; descriptions are CC-BY. The app credits the museum on
  every detail page and displays `copyright_notice` when present.

## Persistence & Caching

- **Favorites**: JSON file in Application Support, written atomically on every
  change. Full artwork snapshots + the IIIF base URL captured at save time.
  A corrupt file loads as empty and is overwritten by the next save.
- **Discovery cache**: the last successful first browse page, as JSON in the
  Caches directory. Best-effort by design: failures are non-fatal.
- **Images**: decoded `UIImage`s in a cost-bounded `NSCache`, on top of a
  256 MB shared `URLCache` for HTTP-level disk caching.

## Accessibility

- Full Dynamic Type support; grids collapse to one column and the highlight
  caption moves below the image at accessibility sizes.
- VoiceOver: combined card labels (title, artist, date, saved state), museum
  `alt_text` on images, header traits on sections, zoom actions in the viewer.
- Reduce Motion disables image fades and zoom springs.
- Dominant colors are decorative only; text always uses semantic system colors
  (plus a fixed scrim under the highlight caption for guaranteed contrast).

## Tradeoffs, Limitations, Next Steps

- **Search deep-paging**: the ARTIC search index caps result windows at 1000
  records, so paging stops there by design.
- **Favorites snapshots are frozen** at save time; they are not refreshed if
  the museum later edits a record. A background reconciliation pass would fix
  this.
- **Image loading is intentionally simple** (async + two cache layers). A
  dedicated pipeline (downsampling, prefetching) would help very long sessions.
- **English-only UI**; strings are extraction-ready (`String Catalogs` enabled)
  but no catalog is committed yet.
- Sensible next steps: detail/saved screenshots in this README, a widget with
  the daily highlight, iPad layout, and share links to artic.edu pages.
