//
//  FeaturedArtworkCard.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// The editorial hero presentation at the top of discovery.
struct FeaturedArtworkCard: View {
    let artwork: Artwork

    private var tint: Color {
        artwork.dominantColor?.swiftUIColor ?? Color.accentColor
    }

    var body: some View {
        NavigationLink(value: artwork) {
            VStack(alignment: .leading, spacing: 0) {
                ArtworkImageView(artwork: artwork, contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .frame(height: 350)
                    .clipped()

                VStack(alignment: .leading, spacing: 10) {
                    Text("TODAY'S ENCOUNTER")
                        .font(.caption.weight(.semibold))
                        .tracking(1.4)
                        .foregroundStyle(.white.opacity(0.8))

                    Text(artwork.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.leading)

                    if let artistDisplay = artwork.artistDisplay {
                        Text(artistDisplay)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.86))
                            .lineLimit(2)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(22)
                .background(
                    LinearGradient(
                        colors: [tint.opacity(0.95), tint.opacity(0.72), Color.black.opacity(0.78)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            }
            .background(Color.secondary.opacity(0.08))
            .clipShape(.rect(cornerRadius: 28))
            .shadow(color: tint.opacity(0.18), radius: 24, y: 12)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens artwork details")
    }
}

