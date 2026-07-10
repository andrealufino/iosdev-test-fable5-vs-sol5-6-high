//
//  FavoritesView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - FavoritesView

/// The saved artworks screen.
///
/// Cells are rendered from persisted snapshots, so the screen works fully
/// offline and keeps artworks that later vanish from API responses. Each cell
/// offers removal via context menu; the detail screen offers the same toggle.
struct FavoritesView: View {

    // MARK: State & Environment

    @Environment(FavoritesStore.self) private var favorites
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Namespace private var zoomNamespace


    // MARK: Body

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Saved")
                .navigationDestination(for: ArtworkRoute.self) { route in
                    ArtworkDetailView(route: route)
                        .navigationTransition(.zoom(sourceID: route.transitionID, in: zoomNamespace))
                }
        }
    }


    // MARK: Computed Properties

    /// Grid layout: two columns, collapsing to one at accessibility text sizes.
    private var gridColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: count)
    }

    /// Grid of saved artworks, or the empty state.
    @ViewBuilder private var content: some View {
        if favorites.favorites.isEmpty {
            ContentUnavailableView {
                Label("No Saved Artworks", systemImage: "bookmark")
            } description: {
                Text("Save artworks you love from the Discover tab and they'll stay here, even offline.")
            }
        } else {
            ScrollView {
                LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 24) {
                    ForEach(favorites.favorites) { favorite in
                        NavigationLink(value: route(for: favorite)) {
                            ArtworkCard(
                                artwork: favorite.artwork,
                                imageURL: favorite.artwork.imageURL(
                                    iiifBaseURL: favorite.iiifBaseURL,
                                    width: .thumbnail
                                ),
                                savedAt: favorite.savedAt
                            )
                        }
                        .buttonStyle(.plain)
                        .matchedTransitionSource(id: "saved-\(favorite.id)", in: zoomNamespace)
                        .contextMenu {
                            Button(role: .destructive) {
                                favorites.removeFavorite(artworkID: favorite.id)
                            } label: {
                                Label("Remove from Saved", systemImage: "bookmark.slash")
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
        }
    }


    // MARK: Private Methods

    /// Navigation route for a saved artwork, using its snapshotted image context.
    ///
    /// - Parameter favorite: The saved artwork.
    private func route(for favorite: FavoriteArtwork) -> ArtworkRoute {
        ArtworkRoute(
            artwork: favorite.artwork,
            iiifBaseURL: favorite.iiifBaseURL,
            transitionID: "saved-\(favorite.id)"
        )
    }
}


// MARK: - Preview

#Preview {
    FavoritesView()
        .environment(FavoritesStore.preview)
        .environment(DiscoveryStore.preview)
}
