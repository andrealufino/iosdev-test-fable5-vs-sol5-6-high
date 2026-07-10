//
//  RootView.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// The app's two-tab navigation container.
struct RootView: View {
    var body: some View {
        TabView {
            Tab("Discover", systemImage: "sparkles.rectangle.stack") {
                NavigationStack {
                    DiscoverView()
                        .navigationDestination(for: Artwork.self) { artwork in
                            ArtworkDetailView(artwork: artwork)
                        }
                }
            }

            Tab("Saved", systemImage: "heart") {
                NavigationStack {
                    FavoritesView()
                        .navigationDestination(for: Artwork.self) { artwork in
                            ArtworkDetailView(artwork: artwork)
                        }
                }
            }
        }
    }
}

#Preview {
    RootView()
        .environment(GalleryStore(client: PreviewArtworkClient()))
        .environment(FavoritesStore(
            storage: JSONFileStorage(fileURL: FileManager.default.temporaryDirectory.appending(path: "preview-favorites.json"))
        ))
}

