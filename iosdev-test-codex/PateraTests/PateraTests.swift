//
//  PateraTests.swift
//  PateraTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Patera

@Suite("Patera core behavior")
struct PateraTests {
    @Test("Search requests encode queries, paging, fields, and public-domain filtering")
    func searchRequestConstruction() throws {
        let request = try ArtworkRequestFactory().makeSearchRequest(
            query: "Monet & water lilies",
            page: 3
        )
        let requestURL = try #require(request.url)
        let components = try #require(
            URLComponents(url: requestURL, resolvingAgainstBaseURL: false)
        )
        let queryItems = try #require(components.queryItems)

        #expect(components.path == "/api/v1/artworks/search")
        #expect(queryItems.first(where: { $0.name == "q" })?.value == "Monet & water lilies")
        #expect(queryItems.first(where: { $0.name == "page" })?.value == "3")
        #expect(queryItems.first(where: { $0.name == "query[term][is_public_domain]" })?.value == "true")
        #expect(queryItems.first(where: { $0.name == "fields" })?.value?.contains("image_id") == true)
    }

    @Test("Complete and incomplete payloads decode without unsafe assumptions")
    func artworkDecoding() throws {
        let data = Data(Self.searchPayload.utf8)
        let response = try JSONDecoder().decode(ArtworkSearchResponse.self, from: data)
        let page = response.normalizedPage()

        #expect(page.artworks.count == 2)
        #expect(page.artworks[0].title == "The Bedroom")
        #expect(page.artworks[0].descriptionText == "A vivid room & a place to rest.")
        #expect(page.artworks[1].title == "Untitled")
        #expect(page.artworks[1].imageURL == nil)
        #expect(page.artworks.map(\.isPublicDomain) == [true, true])
    }

    @Test("Non-public-domain records are filtered even when the server includes them")
    func publicDomainFiltering() throws {
        let response = try JSONDecoder().decode(
            ArtworkSearchResponse.self,
            from: Data(Self.mixedRightsPayload.utf8)
        )

        #expect(response.normalizedPage().artworks.map(\.id) == [1])
    }

    @Test("IIIF URLs use response configuration and recommended dimensions")
    func imageURLConstruction() throws {
        let response = try JSONDecoder().decode(
            ArtworkSearchResponse.self,
            from: Data(Self.searchPayload.utf8)
        )
        let artwork = try #require(response.normalizedPage().artworks.first)

        #expect(artwork.imageURL?.absoluteString == "https://images.example.test/iiif/2/abc-123/full/843,/0/default.jpg")
    }

    @Test("Favorites prevent duplicates, preserve ordering, remove, and persist")
    @MainActor
    func favoritesPersistence() throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString)
            .appending(path: "favorites.json")
        let storage = JSONFileStorage<[Artwork]>(fileURL: fileURL)
        let store = FavoritesStore(storage: storage)
        let first = Self.makeArtwork(id: 1)
        let second = Self.makeArtwork(id: 2)

        store.insert(first)
        store.insert(second)
        store.insert(first)
        #expect(store.artworks.map(\.id) == [2, 1])

        let restoredStore = FavoritesStore(storage: storage)
        #expect(restoredStore.artworks.map(\.id) == [2, 1])

        restoredStore.remove(second)
        #expect(restoredStore.artworks.map(\.id) == [1])
    }

    @Test("A failed refresh preserves already visible content")
    @MainActor
    func failedRefreshPreservesContent() async {
        let initialArtwork = Self.makeArtwork(id: 7)
        let client = SequencedArtworkClient(responses: [
            .page(ArtworkPage(artworks: [initialArtwork], currentPage: 1, totalPages: 1)),
            .failure
        ])
        let cache = JSONFileStorage<[Artwork]>(
            fileURL: FileManager.default.temporaryDirectory
                .appending(path: UUID().uuidString)
                .appending(path: "cache.json")
        )
        let store = GalleryStore(client: client, cache: cache)

        await store.loadInitialContent()
        await store.refresh()

        #expect(store.phase == .loaded)
        #expect(store.artworks == [initialArtwork])
        #expect(store.transientMessage != nil)
    }

    /// Creates a complete deterministic artwork fixture.
    ///
    /// - Parameter id: The fixture identifier.
    /// - Returns: A public-domain artwork.
    private static func makeArtwork(id: Int) -> Artwork {
        Artwork(
            id: id,
            title: "Artwork \(id)",
            artistDisplay: "Artist",
            dateDisplay: "1900",
            imageID: "image-\(id)",
            imageBaseURL: URL(string: "https://example.test/iiif/2"),
            thumbnailAltText: "Artwork fixture",
            thumbnailLQIP: nil,
            placeOfOrigin: "Italy",
            mediumDisplay: "Oil on canvas",
            dimensions: "10 × 20 cm",
            descriptionText: "Description",
            shortDescription: nil,
            copyrightNotice: nil,
            dominantColor: nil,
            isPublicDomain: true
        )
    }

    private static let searchPayload = #"""
    {
      "pagination": { "total_pages": 4, "current_page": 1 },
      "data": [
        {
          "id": 10,
          "title": "The Bedroom",
          "artist_display": "Vincent van Gogh",
          "date_display": "1889",
          "image_id": "abc-123",
          "thumbnail": { "alt_text": "A bedroom" },
          "place_of_origin": "Arles",
          "medium_display": "Oil on canvas",
          "dimensions": "73 × 92 cm",
          "description": "<p>A vivid room &amp; a place to rest.</p>",
          "short_description": "A bedroom.",
          "is_public_domain": true,
          "copyright_notice": null,
          "color": { "h": 40, "l": 34, "s": 65 }
        },
        {
          "id": 11,
          "title": null,
          "image_id": null,
          "is_public_domain": true
        }
      ],
      "config": { "iiif_url": "https://images.example.test/iiif/2" }
    }
    """#

    private static let mixedRightsPayload = #"""
    {
      "pagination": { "total_pages": 1, "current_page": 1 },
      "data": [
        { "id": 1, "title": "Public", "is_public_domain": true },
        { "id": 2, "title": "Restricted", "is_public_domain": false }
      ],
      "config": { "iiif_url": "https://images.example.test/iiif/2" }
    }
    """#
}

/// A deterministic client that returns responses in insertion order.
private actor SequencedArtworkClient: ArtworkClientProtocol {
    enum Response: Sendable {
        case page(ArtworkPage)
        case failure
    }

    private var responses: [Response]

    /// Creates a client with a finite sequence of page responses.
    ///
    /// - Parameter responses: Responses returned in request order.
    init(responses: [Response]) {
        self.responses = responses
    }

    /// Returns the next deterministic page response.
    ///
    /// - Parameters:
    ///   - query: The ignored query.
    ///   - page: The ignored page number.
    /// - Returns: The next configured page.
    /// - Throws: `FixtureError.failure` for a failure response or exhausted sequence.
    func fetchArtworks(query: String, page: Int) async throws -> ArtworkPage {
        guard !responses.isEmpty else { throw FixtureError.failure }
        switch responses.removeFirst() {
        case .page(let page): return page
        case .failure: throw FixtureError.failure
        }
    }

    /// Rejects detail requests because these tests do not use them.
    ///
    /// - Parameter id: The ignored identifier.
    /// - Returns: This method never returns.
    /// - Throws: `FixtureError.failure` for every call.
    func fetchArtwork(id: Int) async throws -> Artwork {
        throw FixtureError.failure
    }
}

/// A deterministic test failure.
private enum FixtureError: LocalizedError {
    case failure

    var errorDescription: String? { "Fixture failure" }
}
