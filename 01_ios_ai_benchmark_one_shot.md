# iOS AI benchmark — one-shot implementation

Work autonomously in the current folder and deliver the complete app described below in this single run.

Do not stop after analysis or produce only a plan. Inspect the environment and all available skills or repository instructions, make reasonable decisions, implement the entire project, build it, run the tests, inspect and fix failures, and leave the folder in a finished state.

Do not ask preference questions. Ask only when an external blocker makes implementation impossible; otherwise make the smallest defensible assumption and record it in the documentation.

Do not optimize for speed of output at the expense of correctness. Before finishing, review the implementation as if it were a pull request: remove accidental complexity, stale code, duplication, inconsistent naming, misleading documentation, and visual rough edges.

## Product brief

Build a small but polished iPhone app that lets people discover public-domain artworks from the Art Institute of Chicago.

Choose a concise, original product name and establish a coherent visual identity. The app must not present itself as an official Art Institute of Chicago product.

The result should feel like a deliberately designed consumer app, not a generic API demo or a collection of default SwiftUI components.

## Platform and constraints

- SwiftUI only.
- iPhone app targeting iOS 26.0 or later.
- Use the Swift version bundled with the installed Xcode.
- No third-party runtime dependencies.
- Create a complete, standard Xcode project in the current folder that opens and builds directly in Xcode.
- An already-installed project-generation tool may be used to generate the checked-in `.xcodeproj`, but the finished project must not require that tool to build.
- Use the real public API. Mock data is allowed only for previews and tests.
- Do not require API keys, accounts, secrets, or manual setup beyond opening and building the project.
- Use an architecture appropriate to the size of the app. Do not add layers, abstractions, or patterns without a concrete reason.
- Follow all relevant skills, plugins, repository instructions, and coding conventions available in your environment.

## API

Use the official Art Institute of Chicago API:

- Documentation: https://api.artic.edu/docs/
- Base URL: `https://api.artic.edu/api/v1`
- Artwork search: `GET /artworks/search`
- Artwork detail: `GET /artworks/{id}`

Retrieve only the fields the app needs. At minimum, expect to use:

`id`, `title`, `artist_display`, `date_display`, `image_id`, `thumbnail`, `place_of_origin`, `medium_display`, `dimensions`, `description`, `short_description`, `is_public_domain`, `copyright_notice`, and `color`.

Only display public-domain artworks. Construct image URLs from the `config.iiif_url` returned by the API and the artwork's `image_id`; do not hardcode the IIIF base URL.

Use the museum's recommended image sizing where appropriate:

`{iiif_url}/{image_id}/full/843,/0/default.jpg`

Handle null, missing, malformed, and HTML-formatted metadata safely. Artwork records without an image must not break the experience.

## Required experience

### Discover

Create a visually distinctive discovery screen containing:

- A prominent featured artwork presentation.
- A browsable collection of public-domain artworks.
- Search by free text.
- Incremental pagination or load-more behavior.
- Pull to refresh.
- A clear path to saved artworks.
- A tasteful way to use an artwork's dominant-color metadata when available, without harming readability or accessibility.

The layout should adapt well across current iPhone sizes and portrait orientation. The featured area and collection should feel composed as one design rather than unrelated widgets.

### Artwork detail

Create an immersive detail screen containing:

- A high-quality artwork image.
- Title, artist, and date.
- Relevant available metadata such as origin, medium, dimensions, and description.
- Graceful omission of absent metadata.
- A save/remove-favorite action.
- An optional focused or full-screen image viewing interaction if it improves the design.

Do not render raw HTML. Convert API descriptions into safe, readable text.

### Favorites

- Users can save and remove artworks.
- Favorites persist across launches.
- The favorites screen has a considered empty state.
- Saved content remains useful if an artwork later disappears from the current network response.
- Avoid duplicate favorites and keep ordering deterministic.

## States and resilience

Design and implement intentional states for:

- Initial loading.
- Pagination loading.
- Empty discovery results.
- Empty search results.
- Empty favorites.
- Recoverable network failure.
- Missing artwork image.
- Malformed or incomplete API data.
- Offline launch after at least one successful session, using a lightweight and proportionate caching approach.

A failed refresh must not unnecessarily destroy content that is already visible.

## UX quality

- Support light and dark appearance.
- Support Dynamic Type without clipping important content.
- Provide useful VoiceOver labels, values, traits, and reading order.
- Respect Reduce Motion.
- Use semantic system colors and maintain sufficient contrast.
- Make touch targets appropriately sized.
- Use platform conventions, but do not settle for a visually generic result.
- Add subtle animation or transitions only where they clarify hierarchy or state.
- Keep scrolling smooth and avoid obviously wasteful repeated work.

## Code quality

- Keep responsibilities and data flow clear.
- Prefer precise names and small, focused types.
- Avoid dead code, placeholder implementations, force unwraps, swallowed errors, and debug logging left in production paths.
- Model loading and error states explicitly rather than inferring them from unrelated values.
- Make cancellation and stale search responses safe.
- Keep UI code readable; extract reusable components when that improves comprehension, not merely to reduce line count.
- Document non-obvious decisions, invariants, and API quirks. Do not narrate self-evident code with comments.

## Tests

Add a focused test suite covering the highest-risk behavior. At minimum test:

- API request construction, query encoding, and public-domain filtering.
- Decoding representative complete and incomplete artwork payloads.
- IIIF image URL construction using API configuration.
- Favorite insertion, removal, duplicate prevention, ordering, and persistence behavior.
- At least one important state transition or concurrency edge case, such as stale search-result suppression or preserving content after a failed refresh.

Tests must be deterministic and must not depend on the live API.

## Documentation

Create all of the following:

### `README.md`

Include:

- Product overview and feature summary.
- Screenshots section with clear placeholders or generated simulator screenshots if available.
- Requirements and exact build/run instructions.
- Project structure.
- Architecture and data-flow summary.
- API usage, image URL construction, attribution, and public-domain handling.
- Persistence and caching behavior.
- Accessibility support.
- Testing instructions.
- Key tradeoffs, known limitations, and sensible next steps.

### `ARCHITECTURE.md`

Explain:

- Architectural boundaries and why they fit this app.
- Ownership of state and dependencies.
- Networking, decoding, caching, persistence, and error propagation.
- Search cancellation and pagination behavior.
- Navigation and data flow.
- Test strategy.
- Alternatives considered and rejected.

Use concrete references to the implemented types and files. Do not write generic architecture theory.

### DocC

Add a DocC catalog to the app target containing:

- A useful landing page.
- At least one article describing the app's data flow or core subsystem.
- Symbol documentation for the important reusable or architectural types.

The DocC content must match the implementation.

### Source documentation

Use documentation comments for public or conceptually important APIs and short implementation comments only where the reasoning is not obvious.

## Acceptance criteria

The task is complete only when:

- The project builds for an iOS 26 simulator using `xcodebuild`.
- The test suite passes using `xcodebuild test`.
- There are no known compiler errors or warnings introduced by the project.
- The app launches without configuration and can load real artwork data.
- Search, pagination, detail navigation, favorites, persistence, refresh, and retry work.
- All required states are visibly represented.
- Documentation describes the code that actually exists.
- No secrets, generated build artifacts, user-specific paths, or irrelevant files are committed.

## Final response

Finish with a concise report containing:

- The chosen product name and the main design idea.
- What was implemented.
- The most important architectural decisions.
- Build and test commands executed, with their results.
- Any remaining limitation or unverified behavior.
