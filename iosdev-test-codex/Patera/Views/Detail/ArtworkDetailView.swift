//
//  ArtworkDetailView.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// An immersive artwork reading view with live detail enrichment and saving.
struct ArtworkDetailView: View {
    @Environment(GalleryStore.self) private var galleryStore
    @Environment(FavoritesStore.self) private var favoritesStore
    @Environment(\.accessibilityReduceMotion) private var isReduceMotionEnabled
    @State private var artwork: Artwork
    @State private var isImageViewerPresented = false

    /// Creates detail state from an existing search or favorite snapshot.
    ///
    /// - Parameter artwork: The immediately available artwork snapshot.
    init(artwork: Artwork) {
        _artwork = State(initialValue: artwork)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Button {
                    guard artwork.imageURL != nil else { return }
                    isImageViewerPresented = true
                } label: {
                    ArtworkImageView(artwork: artwork, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 300)
                        .background(Color.secondary.opacity(0.06))
                }
                .buttonStyle(.plain)
                .accessibilityHint(artwork.imageURL == nil ? "Image unavailable" : "Opens full-screen image")

                VStack(alignment: .leading, spacing: 28) {
                    header
                    metadata

                    if let description = artwork.preferredDescription {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("About this work")
                                .font(.title3.bold())
                            Text(description)
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .lineSpacing(4)
                        }
                    }

                    Text("Artwork data provided by the Art Institute of Chicago. Patera is an independent, unofficial app.")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                .padding(22)
            }
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withAnimation(isReduceMotionEnabled ? nil : .snappy) {
                        favoritesStore.toggle(artwork)
                    }
                } label: {
                    Label(
                        favoritesStore.contains(artwork) ? "Remove from saved" : "Save artwork",
                        systemImage: favoritesStore.contains(artwork) ? "heart.fill" : "heart"
                    )
                }
                .frame(minWidth: 44, minHeight: 44)
            }
        }
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $isImageViewerPresented) {
            ArtworkImageViewer(artwork: artwork)
        }
        .task(id: artwork.id) {
            let updatedArtwork = await galleryStore.detailedArtwork(for: artwork)
            guard updatedArtwork != artwork else { return }
            artwork = updatedArtwork
            favoritesStore.updateIfSaved(updatedArtwork)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(artwork.title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)

            if let artistDisplay = artwork.artistDisplay {
                Text(artistDisplay)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            if let dateDisplay = artwork.dateDisplay {
                Text(dateDisplay)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    @ViewBuilder
    private var metadata: some View {
        let rows = metadataRows
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(rows) { row in
                    LabeledContent(row.label, value: row.value)
                        .font(.subheadline)
                        .padding(.vertical, 12)
                    if row.id != rows.last?.id {
                        Divider()
                    }
                }
            }
            .padding(.horizontal, 16)
            .background(Color.secondary.opacity(0.07), in: .rect(cornerRadius: 18))
        }
    }

    private var metadataRows: [MetadataRow] {
        [
            artwork.placeOfOrigin.map { MetadataRow(label: "Origin", value: $0) },
            artwork.mediumDisplay.map { MetadataRow(label: "Medium", value: $0) },
            artwork.dimensions.map { MetadataRow(label: "Dimensions", value: $0) },
            artwork.copyrightNotice.map { MetadataRow(label: "Rights", value: $0) }
        ].compactMap { $0 }
    }
}

/// A stable, identifiable metadata row.
private struct MetadataRow: Identifiable {
    let label: String
    let value: String

    var id: String { label }
}

