//
//  RootView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - RootView

/// Top-level tab layout: the Discover feed and the saved artworks.
struct RootView: View {

    // MARK: Body

    var body: some View {
        TabView {
            Tab("Discover", systemImage: "photo.on.rectangle.angled") {
                DiscoverView()
            }
            Tab("Saved", systemImage: "bookmark") {
                FavoritesView()
            }
        }
    }
}


// MARK: - ArtworkRoute

/// Navigation payload for pushing an artwork detail screen.
///
/// Carries the artwork snapshot, the IIIF base URL valid in the originating
/// context (live API or favorite snapshot), and the zoom-transition source
/// identifier of the tapped element.
struct ArtworkRoute: Hashable {

    /// The artwork to present.
    let artwork: Artwork
    /// IIIF base URL to build image URLs with, from the originating context.
    let iiifBaseURL: URL?
    /// Matched transition source identifier of the element that was tapped.
    let transitionID: String
}


// MARK: - Preview

#Preview {
    RootView()
        .environment(DiscoveryStore.preview)
        .environment(FavoritesStore.preview)
}
