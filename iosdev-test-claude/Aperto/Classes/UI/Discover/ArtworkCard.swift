//
//  ArtworkCard.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - ArtworkCard

/// Grid cell presenting one artwork: image, serif title, artist line.
///
/// The image keeps the artwork's own aspect ratio (clamped by the model), so
/// the grid reads like a gallery wall rather than a uniform table of crops.
struct ArtworkCard: View {

    // MARK: State & Environment

    @Environment(FavoritesStore.self) private var favorites

    /// The artwork to present.
    let artwork: Artwork
    /// Resolved image URL for the cell, or `nil` when unavailable.
    let imageURL: URL?
    /// When set, the card shows the save date. Used on the Saved screen.
    var savedAt: Date?


    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ArtworkImageView(url: imageURL, artwork: artwork)
                .aspectRatio(artwork.imageAspectRatio, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(alignment: .topTrailing) {
                    if favorites.isFavorite(artworkID: artwork.id) {
                        Image(systemName: "bookmark.fill")
                            .font(.footnote)
                            .foregroundStyle(.white)
                            .shadow(radius: 3)
                            .padding(10)
                            .accessibilityHidden(true)
                    }
                }
            Text(artwork.title)
                .font(.subheadline.weight(.medium))
                .fontDesign(.serif)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
            if let artistName = artwork.artistName, !artistName.isEmpty {
                Text(artistName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if let savedAt {
                Text("Saved \(savedAt, format: .relative(presentation: .named))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }


    // MARK: Computed Properties

    /// Spoken description combining the visible metadata.
    private var accessibilityDescription: String {
        var parts = [artwork.title]
        if let artistName = artwork.artistName, !artistName.isEmpty {
            parts.append(artistName)
        }
        if let dateDisplay = artwork.dateDisplay, !dateDisplay.isEmpty {
            parts.append(dateDisplay)
        }
        if favorites.isFavorite(artworkID: artwork.id) {
            parts.append("Saved")
        }
        return parts.joined(separator: ", ")
    }
}


// MARK: - Preview

#Preview(traits: .sizeThatFitsLayout) {
    ArtworkCard(artwork: .previewBedroom, imageURL: nil)
        .frame(width: 180)
        .padding()
        .environment(FavoritesStore.preview)
}
