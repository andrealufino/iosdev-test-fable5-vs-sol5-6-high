//
//  FavoritesStore.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Observation


// MARK: - FavoritesStore

/// Owns the user's saved artworks and their persistence.
///
/// Favorites are full ``FavoriteArtwork`` snapshots kept newest-first in a JSON
/// file inside Application Support. Writes are atomic and happen on every
/// mutation; the array order in memory is the persisted order, which keeps
/// ordering deterministic across launches.
@Observable
final class FavoritesStore {

    /// Saved artworks, newest first.
    private(set) var favorites: [FavoriteArtwork] = []

    /// Location of the persisted JSON file.
    private let fileURL: URL


    // MARK: Initialization

    /// Creates a store and loads previously saved favorites from disk.
    ///
    /// - Parameter fileURL: Storage location override, used by tests. Defaults
    ///   to `Application Support/favorites.json`.
    init(fileURL: URL? = nil) {
        self.fileURL = fileURL
            ?? URL.applicationSupportDirectory.appending(path: "favorites.json")
        loadFromDisk()
    }


    // MARK: Public Methods

    /// Whether an artwork is currently saved.
    ///
    /// - Parameter artworkID: The museum identifier of the artwork.
    /// - Returns: `true` when the artwork is in the favorites list.
    func isFavorite(artworkID: Int) -> Bool {
        favorites.contains { $0.id == artworkID }
    }

    /// Saves an artwork, or removes it when it is already saved.
    ///
    /// - Parameters:
    ///   - artwork: The artwork to toggle.
    ///   - iiifBaseURL: IIIF base URL to snapshot for offline image loading.
    func toggleFavorite(for artwork: Artwork, iiifBaseURL: URL?) {
        if isFavorite(artworkID: artwork.id) {
            removeFavorite(artworkID: artwork.id)
        } else {
            add(artwork, iiifBaseURL: iiifBaseURL)
        }
    }

    /// Saves an artwork snapshot at the top of the list.
    ///
    /// Adding an artwork that is already saved is a no-op, which prevents
    /// duplicate favorites.
    ///
    /// - Parameters:
    ///   - artwork: The artwork to save.
    ///   - iiifBaseURL: IIIF base URL to snapshot for offline image loading.
    func add(_ artwork: Artwork, iiifBaseURL: URL?) {
        guard !isFavorite(artworkID: artwork.id) else { return }
        let favorite = FavoriteArtwork(artwork: artwork, iiifBaseURL: iiifBaseURL, savedAt: .now)
        favorites.insert(favorite, at: 0)
        persistToDisk()
    }

    /// Removes a saved artwork.
    ///
    /// - Parameter artworkID: The museum identifier of the artwork to remove.
    func removeFavorite(artworkID: Int) {
        let countBefore = favorites.count
        favorites.removeAll { $0.id == artworkID }
        guard favorites.count != countBefore else { return }
        persistToDisk()
    }


    // MARK: Private Methods

    /// Loads favorites from disk, treating a missing or corrupt file as empty.
    ///
    /// A corrupt store is recovered by starting fresh: the next successful save
    /// overwrites the broken file.
    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        favorites = (try? JSONDecoder().decode([FavoriteArtwork].self, from: data)) ?? []
    }

    /// Writes favorites to disk atomically.
    ///
    /// A failed write is intentionally non-fatal: favorites stay usable in
    /// memory and the next mutation retries the save.
    private func persistToDisk() {
        let directory = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(favorites) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
