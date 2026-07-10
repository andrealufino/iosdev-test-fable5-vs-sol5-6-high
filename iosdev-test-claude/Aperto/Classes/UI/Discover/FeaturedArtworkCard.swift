//
//  FeaturedArtworkCard.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - FeaturedArtworkCard

/// Hero presentation of the daily highlighted artwork.
///
/// The image sits on an ambient glow tinted with the artwork's dominant color;
/// title and artist are overlaid on a dark scrim for guaranteed contrast. At
/// accessibility text sizes the overlay moves below the image so large type is
/// never clipped.
struct FeaturedArtworkCard: View {

    // MARK: State & Environment

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The highlighted artwork.
    let artwork: Artwork
    /// Resolved image URL for the hero, or `nil` when unavailable.
    let imageURL: URL?


    // MARK: Body

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if dynamicTypeSize.isAccessibilitySize {
                image
                caption
                    .padding(.horizontal, 4)
            } else {
                image
                    .overlay(alignment: .bottomLeading) {
                        LinearGradient(
                            colors: [.black.opacity(0.75), .clear],
                            startPoint: .bottom,
                            endPoint: .center
                        )
                        .accessibilityHidden(true)
                    }
                    .overlay(alignment: .bottomLeading) {
                        caption
                            .environment(\.colorScheme, .dark)
                            .padding(20)
                    }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
    }


    // MARK: Computed Properties

    /// The hero image with its dominant-color ambient glow.
    private var image: some View {
        ArtworkImageView(url: imageURL, artwork: artwork)
            .aspectRatio(0.85, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .background {
                RoundedRectangle(cornerRadius: 24)
                    .fill(artwork.color?.displayColor ?? .clear)
                    .opacity(0.4)
                    .blur(radius: 32)
                    .offset(y: 14)
                    .accessibilityHidden(true)
            }
    }

    /// Title and attribution block.
    private var caption: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(artwork.title)
                .font(.title2.weight(.semibold))
                .fontDesign(.serif)
                .lineLimit(3)
            Text(attribution)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .multilineTextAlignment(.leading)
    }

    /// Artist and date joined on one line, omitting missing parts.
    private var attribution: String {
        [artwork.artistName, artwork.dateDisplay]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    /// Spoken description of the highlight.
    private var accessibilityDescription: String {
        "Today's highlight: \(artwork.title), \(attribution)"
    }
}


// MARK: - Preview

#Preview(traits: .sizeThatFitsLayout) {
    FeaturedArtworkCard(artwork: .previewBedroom, imageURL: nil)
        .padding()
}
