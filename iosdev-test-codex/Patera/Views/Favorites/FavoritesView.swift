//
//  FavoritesView.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// The persistent saved-artwork collection and its considered empty state.
struct FavoritesView: View {
    @Environment(FavoritesStore.self) private var favoritesStore

    var body: some View {
        Group {
            if favoritesStore.artworks.isEmpty {
                ContentUnavailableView {
                    Label("Your quiet collection", systemImage: "heart")
                } description: {
                    Text("Save works that stay with you. Their details remain available even when you are offline.")
                }
            } else {
                List {
                    Section {
                        ForEach(favoritesStore.artworks) { artwork in
                            NavigationLink(value: artwork) {
                                FavoriteRow(artwork: artwork)
                            }
                            .swipeActions {
                                Button("Remove", systemImage: "trash", role: .destructive) {
                                    favoritesStore.remove(artwork)
                                }
                            }
                        }
                    } header: {
                        Text("\(favoritesStore.artworks.count) saved \(favoritesStore.artworks.count == 1 ? "work" : "works")")
                    } footer: {
                        Text("Patera keeps complete artwork details on this device for offline reading.")
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Saved")
        .overlay(alignment: .bottom) {
            if let message = favoritesStore.persistenceErrorMessage {
                MessageBanner(message: message) {
                    favoritesStore.clearPersistenceError()
                }
                .padding()
            }
        }
    }
}

/// A compact list presentation for a saved artwork snapshot.
private struct FavoriteRow: View {
    let artwork: Artwork

    var body: some View {
        HStack(spacing: 16) {
            ArtworkImageView(artwork: artwork, contentMode: .fill)
                .frame(width: 72, height: 86)
                .clipped()
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 5) {
                Text(artwork.title)
                    .font(.headline)
                    .lineLimit(2)
                if let artistDisplay = artwork.artistDisplay {
                    Text(artistDisplay)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                if let dateDisplay = artwork.dateDisplay {
                    Text(dateDisplay)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
