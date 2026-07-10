//
//  FavoritesStore.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Observation

/// Owns the ordered collection of favorite artworks and its persistence.
@MainActor
@Observable
final class FavoritesStore {
    private(set) var artworks: [Artwork]
    private(set) var persistenceErrorMessage: String?

    private let storage: JSONFileStorage<[Artwork]>

    /// Creates a favorites store and restores its persisted artwork snapshots.
    ///
    /// - Parameter storage: The JSON storage used across launches.
    init(
        storage: JSONFileStorage<[Artwork]> = .applicationSupport(filename: "favorites.json")
    ) {
        self.storage = storage
        do {
            artworks = try storage.load() ?? []
            persistenceErrorMessage = nil
        } catch {
            artworks = []
            persistenceErrorMessage = "Saved artworks could not be restored."
        }
    }

    /// Reports whether an artwork is currently saved.
    ///
    /// - Parameter artwork: The artwork to inspect.
    /// - Returns: `true` when an artwork with the same identifier is saved.
    func contains(_ artwork: Artwork) -> Bool {
        artworks.contains { $0.id == artwork.id }
    }

    /// Adds or removes an artwork according to its current saved state.
    ///
    /// - Parameter artwork: The artwork to toggle.
    func toggle(_ artwork: Artwork) {
        if contains(artwork) {
            remove(artwork)
        } else {
            insert(artwork)
        }
    }

    /// Inserts a new artwork at the front while preventing duplicates.
    ///
    /// - Parameter artwork: The complete artwork snapshot to save.
    func insert(_ artwork: Artwork) {
        guard !contains(artwork) else { return }
        artworks.insert(artwork, at: 0)
        persist()
    }

    /// Removes every stored snapshot matching an artwork identifier.
    ///
    /// - Parameter artwork: The artwork to remove.
    func remove(_ artwork: Artwork) {
        artworks.removeAll { $0.id == artwork.id }
        persist()
    }

    /// Updates a saved snapshot without changing its deterministic order.
    ///
    /// - Parameter artwork: The richer artwork detail to store.
    func updateIfSaved(_ artwork: Artwork) {
        guard let index = artworks.firstIndex(where: { $0.id == artwork.id }) else { return }
        artworks[index] = artwork
        persist()
    }

    /// Clears a dismissible persistence warning.
    func clearPersistenceError() {
        persistenceErrorMessage = nil
    }

    /// Writes the complete ordered favorites collection atomically.
    private func persist() {
        do {
            try storage.save(artworks)
            persistenceErrorMessage = nil
        } catch {
            persistenceErrorMessage = "The saved collection could not be updated."
        }
    }
}
