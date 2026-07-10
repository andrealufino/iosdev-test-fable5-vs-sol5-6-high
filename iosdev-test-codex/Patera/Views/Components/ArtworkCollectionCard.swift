//
//  ArtworkCollectionCard.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// A compact collection card that adapts to grid and accessibility layouts.
struct ArtworkCollectionCard: View {
    let artwork: Artwork

    var body: some View {
        NavigationLink(value: artwork) {
            VStack(alignment: .leading, spacing: 12) {
                ArtworkImageView(artwork: artwork, contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .aspectRatio(0.82, contentMode: .fit)
                    .clipped()
                    .background(Color.secondary.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 4) {
                    Text(artwork.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)

                    if let artistDisplay = artwork.artistDisplay {
                        Text(artistDisplay)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)
                    }
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens artwork details")
    }
}

