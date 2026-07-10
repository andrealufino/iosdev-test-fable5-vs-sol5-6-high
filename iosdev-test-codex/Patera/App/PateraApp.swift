//
//  PateraApp.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// The application entry point and dependency composition root.
@main
struct PateraApp: App {
    @State private var galleryStore = GalleryStore()
    @State private var favoritesStore = FavoritesStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(galleryStore)
                .environment(favoritesStore)
                .tint(Color.accentColor)
        }
    }
}

