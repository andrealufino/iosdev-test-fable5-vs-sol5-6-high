//
//  ArtworkDetailView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - ArtworkDetailView

/// Immersive artwork page: hero image, attribution, metadata, description.
///
/// The screen renders immediately from the route's snapshot, then enriches it
/// with the full record from `GET /artworks/{id}` (the search feed carries only
/// card-level fields). If enrichment fails — typically offline — the snapshot
/// remains fully usable and a compact retry row appears instead of the
/// extended metadata.
struct ArtworkDetailView: View {

    /// State of the full-record enrichment request.
    private enum EnrichmentPhase: Equatable {
        case loading
        case loaded
        case failed
    }


    // MARK: State & Environment

    @Environment(FavoritesStore.self) private var favorites
    @Environment(DiscoveryStore.self) private var discovery
    @State private var artwork: Artwork
    @State private var iiifBaseURL: URL?
    @State private var enrichment: EnrichmentPhase = .loading
    @State private var isPresentingViewer = false


    // MARK: Initialization

    /// Creates the detail screen from a navigation route.
    ///
    /// - Parameter route: The artwork snapshot and its image context.
    init(route: ArtworkRoute) {
        _artwork = State(initialValue: route.artwork)
        _iiifBaseURL = State(initialValue: route.iiifBaseURL)
    }


    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                heroImage
                VStack(alignment: .leading, spacing: 20) {
                    titleBlock
                    saveButton
                    metadataSection
                    descriptionSection
                    attributionFooter
                }
                .padding(20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await enrich()
        }
        .fullScreenCover(isPresented: $isPresentingViewer) {
            ArtworkZoomView(
                imageURL: artwork.imageURL(iiifBaseURL: iiifBaseURL, width: .standard),
                artwork: artwork
            )
        }
    }


    // MARK: Computed Properties

    /// Hero image on an ambient dominant-color wash. Tapping opens the
    /// full-screen viewer when an image exists.
    private var heroImage: some View {
        ArtworkImageView(
            url: artwork.imageURL(iiifBaseURL: iiifBaseURL, width: .standard),
            artwork: artwork
        )
        .aspectRatio(artwork.imageAspectRatio, contentMode: .fit)
        .background {
            (artwork.color?.displayColor ?? .clear)
                .opacity(0.25)
                .blur(radius: 40)
                .accessibilityHidden(true)
        }
        .onTapGesture {
            guard artwork.imageID != nil else { return }
            isPresentingViewer = true
        }
        .accessibilityLabel(artwork.thumbnail?.altText ?? "Image of \(artwork.title)")
        .accessibilityHint(artwork.imageID == nil ? "" : "Double tap to view full screen")
        .accessibilityAddTraits(artwork.imageID == nil ? [] : .isButton)
    }

    /// Title, artist attribution, and date.
    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(artwork.title)
                .font(.title.weight(.semibold))
                .fontDesign(.serif)
                .accessibilityAddTraits(.isHeader)
            if let artistDisplay = artwork.artistDisplay, !artistDisplay.isEmpty {
                Text(artistDisplay)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let dateDisplay = artwork.dateDisplay, !dateDisplay.isEmpty {
                Text(dateDisplay)
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    /// Save / remove toggle with state-dependent label and icon.
    private var saveButton: some View {
        Button {
            favorites.toggleFavorite(for: artwork, iiifBaseURL: iiifBaseURL)
        } label: {
            Label(
                isFavorite ? "Saved" : "Save",
                systemImage: isFavorite ? "bookmark.fill" : "bookmark"
            )
            .frame(minWidth: 100)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(isFavorite ? .secondary : .accentColor)
        .sensoryFeedback(.success, trigger: isFavorite)
        .accessibilityLabel(isFavorite ? "Remove from saved artworks" : "Save artwork")
    }

    /// Whether the artwork is currently saved.
    private var isFavorite: Bool {
        favorites.isFavorite(artworkID: artwork.id)
    }

    /// Extended metadata rows, a loading row, or a compact retry row.
    @ViewBuilder private var metadataSection: some View {
        let rows = metadataRows
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Divider()
                ForEach(rows, id: \.label) { row in
                    LabeledContent(row.label, value: row.value)
                        .font(.subheadline)
                }
                Divider()
            }
        } else if enrichment == .loading {
            HStack(spacing: 10) {
                ProgressView()
                Text("Loading details…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        } else if enrichment == .failed {
            StatusBanner(
                message: "Couldn't load full details.",
                systemImage: "exclamationmark.triangle",
                retryAction: {
                    Task { await enrich(force: true) }
                }
            )
        }
    }

    /// The metadata rows that have a value, in display order.
    private var metadataRows: [(label: String, value: String)] {
        [
            ("Origin", artwork.placeOfOrigin),
            ("Medium", artwork.mediumDisplay),
            ("Dimensions", artwork.dimensions),
        ]
        .compactMap { label, value in
            guard let value, !value.isEmpty else { return nil }
            return (label, value)
        }
    }

    /// Long-form description, rendered as plain text in a serif face.
    @ViewBuilder private var descriptionSection: some View {
        let text = descriptionText
        if !text.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("About This Work")
                    .font(.footnote.smallCaps().weight(.semibold))
                    .tracking(1.4)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                Text(text)
                    .font(.body)
                    .fontDesign(.serif)
                    .lineSpacing(4)
            }
        }
    }

    /// Stripped-HTML description, falling back to the short description.
    private var descriptionText: String {
        if let descriptionHTML = artwork.descriptionHTML, !descriptionHTML.isEmpty {
            return descriptionHTML.htmlStripped
        }
        return artwork.shortDescription?.htmlStripped ?? ""
    }

    /// Licensing badge, copyright notice, and data attribution.
    private var attributionFooter: some View {
        VStack(alignment: .leading, spacing: 6) {
            if artwork.isPublicDomain {
                Label("Public Domain", systemImage: "checkmark.seal")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            if let copyrightNotice = artwork.copyrightNotice, !copyrightNotice.isEmpty {
                Text(copyrightNotice)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            Text("Artwork data courtesy of the Art Institute of Chicago API.")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 8)
    }


    // MARK: Private Methods

    /// Fetches the full record and replaces the snapshot on success.
    ///
    /// - Parameter force: Re-runs the request after a failure (retry button).
    private func enrich(force: Bool = false) async {
        guard enrichment == .loading || force else { return }
        enrichment = .loading
        do {
            let detail = try await discovery.loadArtworkDetail(withID: artwork.id)
            artwork = detail.artwork
            iiifBaseURL = detail.iiifBaseURL ?? iiifBaseURL
            enrichment = .loaded
        } catch is CancellationError {
            // The screen was dismissed; nothing to update.
        } catch {
            guard (error as? URLError)?.code != .cancelled else { return }
            enrichment = .failed
        }
    }
}


// MARK: - Preview

#Preview {
    NavigationStack {
        ArtworkDetailView(
            route: ArtworkRoute(artwork: .previewBedroom, iiifBaseURL: nil, transitionID: "preview")
        )
    }
    .environment(FavoritesStore.preview)
    .environment(DiscoveryStore.preview)
}
