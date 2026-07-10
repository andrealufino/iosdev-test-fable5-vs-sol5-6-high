//
//  FavoritesStoreTests.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Aperto


// MARK: - Favorites Store

@Suite("Favorites store")
struct FavoritesStoreTests {

    private let iiifBaseURL = URL(string: "https://www.artic.edu/iiif/2")

    @Test("Toggling saves and removes an artwork")
    func toggle() {
        let store = FavoritesStore(fileURL: temporaryFileURL(name: "favorites"))
        let artwork = Artwork.stub(id: 1)

        store.toggleFavorite(for: artwork, iiifBaseURL: iiifBaseURL)
        #expect(store.isFavorite(artworkID: 1))
        #expect(store.favorites.count == 1)

        store.toggleFavorite(for: artwork, iiifBaseURL: iiifBaseURL)
        #expect(!store.isFavorite(artworkID: 1))
        #expect(store.favorites.isEmpty)
    }

    @Test("Adding the same artwork twice never duplicates it")
    func duplicatePrevention() {
        let store = FavoritesStore(fileURL: temporaryFileURL(name: "favorites"))
        let artwork = Artwork.stub(id: 1)

        store.add(artwork, iiifBaseURL: iiifBaseURL)
        store.add(artwork, iiifBaseURL: iiifBaseURL)

        #expect(store.favorites.count == 1)
    }

    @Test("Favorites are ordered newest first, deterministically")
    func ordering() {
        let store = FavoritesStore(fileURL: temporaryFileURL(name: "favorites"))

        store.add(.stub(id: 1), iiifBaseURL: iiifBaseURL)
        store.add(.stub(id: 2), iiifBaseURL: iiifBaseURL)
        store.add(.stub(id: 3), iiifBaseURL: iiifBaseURL)

        #expect(store.favorites.map(\.id) == [3, 2, 1])
    }

    @Test("Favorites persist across store instances, including order and snapshot")
    func persistence() {
        let fileURL = temporaryFileURL(name: "favorites")

        let first = FavoritesStore(fileURL: fileURL)
        first.add(.stub(id: 1, title: "First"), iiifBaseURL: iiifBaseURL)
        first.add(.stub(id: 2, title: "Second"), iiifBaseURL: iiifBaseURL)

        let reloaded = FavoritesStore(fileURL: fileURL)
        #expect(reloaded.favorites.map(\.id) == [2, 1])
        #expect(reloaded.favorites.last?.artwork.title == "First")
        #expect(reloaded.favorites.first?.iiifBaseURL == iiifBaseURL)
    }

    @Test("Removal persists")
    func removalPersists() {
        let fileURL = temporaryFileURL(name: "favorites")

        let first = FavoritesStore(fileURL: fileURL)
        first.add(.stub(id: 1), iiifBaseURL: iiifBaseURL)
        first.add(.stub(id: 2), iiifBaseURL: iiifBaseURL)
        first.removeFavorite(artworkID: 1)

        let reloaded = FavoritesStore(fileURL: fileURL)
        #expect(reloaded.favorites.map(\.id) == [2])
    }

    @Test("A corrupt favorites file loads as empty instead of crashing")
    func corruptFile() throws {
        let fileURL = temporaryFileURL(name: "favorites")
        try Data("not valid json {{{".utf8).write(to: fileURL)

        let store = FavoritesStore(fileURL: fileURL)
        #expect(store.favorites.isEmpty)

        // The store must recover: the next save overwrites the broken file.
        store.add(.stub(id: 1), iiifBaseURL: iiifBaseURL)
        let reloaded = FavoritesStore(fileURL: fileURL)
        #expect(reloaded.favorites.map(\.id) == [1])
    }
}
