//
//  ApertoApp.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - ApertoApp

/// App entry point. Owns the two stores and injects them, plus the artwork
/// provider, through the environment — the app's single composition root.
@main
struct ApertoApp: App {

    // MARK: State & Environment

    @State private var discoveryStore: DiscoveryStore
    @State private var favoritesStore: FavoritesStore


    // MARK: Initialization

    /// Wires the live API provider into the stores and sizes the shared URL
    /// cache so IIIF images survive between sessions on disk.
    init() {
        URLCache.shared = URLCache(
            memoryCapacity: 32 * 1024 * 1024,
            diskCapacity: 256 * 1024 * 1024
        )
        let provider = ArticArtworkProvider()
        _discoveryStore = State(initialValue: DiscoveryStore(provider: provider, cache: .standard()))
        _favoritesStore = State(initialValue: FavoritesStore())
    }


    // MARK: Body

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(discoveryStore)
                .environment(favoritesStore)
        }
    }
}
