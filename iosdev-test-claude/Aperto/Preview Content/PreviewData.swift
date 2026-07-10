//
//  PreviewData.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - Preview Artworks

extension Artwork {

    /// Complete sample record used across previews.
    static let previewBedroom = Artwork(
        id: 28560,
        title: "The Bedroom",
        artistDisplay: "Vincent van Gogh (Dutch, 1853–1890)",
        dateDisplay: "1889",
        imageID: nil,
        thumbnail: Thumbnail(lqip: nil, width: 12614, height: 9875, altText: "Painting of a bedroom with blue walls."),
        placeOfOrigin: "Saint-Rémy-de-Provence",
        mediumDisplay: "Oil on canvas",
        dimensions: "73.6 × 92.3 cm (29 × 36 5/16 in.)",
        descriptionHTML: "<p>Vincent van Gogh so highly esteemed his bedroom painting that he made three distinct versions.</p>",
        shortDescription: "Van Gogh's bedroom in Arles.",
        isPublicDomain: true,
        copyrightNotice: nil,
        color: DominantColor(hue: 40, saturation: 65, lightness: 34)
    )

    /// Minimal sample record: no image, no metadata beyond the title.
    static let previewMinimal = Artwork(
        id: 21023,
        title: "Buddha Shakyamuni Seated in Meditation",
        artistDisplay: nil,
        dateDisplay: "12th century",
        imageID: nil,
        thumbnail: nil,
        placeOfOrigin: nil,
        mediumDisplay: nil,
        dimensions: nil,
        descriptionHTML: nil,
        shortDescription: nil,
        isPublicDomain: true,
        copyrightNotice: nil,
        color: DominantColor(hue: 164, saturation: 0, lightness: 82)
    )

    /// A small set of records for list previews.
    static let previewCollection: [Artwork] = [.previewBedroom, .previewMinimal]
}


// MARK: - PreviewArtworkProvider

/// Deterministic provider serving the sample records to previews.
struct PreviewArtworkProvider: ArtworkProvider {

    /// Returns the sample collection as a single page.
    ///
    /// - Parameters:
    ///   - query: Ignored.
    ///   - page: Ignored.
    /// - Returns: A page with the preview artworks.
    func artworks(matching query: String?, page: Int) async throws -> ArtworkPage {
        ArtworkPage(artworks: Artwork.previewCollection, currentPage: 1, hasMorePages: false, iiifBaseURL: nil)
    }

    /// Returns the matching sample record, or the first one.
    ///
    /// - Parameter id: The requested identifier.
    /// - Returns: The sample artwork detail.
    func artwork(withID id: Int) async throws -> ArtworkDetail {
        let artwork = Artwork.previewCollection.first { $0.id == id } ?? .previewBedroom
        return ArtworkDetail(artwork: artwork, iiifBaseURL: nil)
    }
}


// MARK: - Preview Stores

extension DiscoveryStore {

    /// Store preloaded with the sample collection.
    static var preview: DiscoveryStore {
        DiscoveryStore(provider: PreviewArtworkProvider())
    }
}

extension FavoritesStore {

    /// Store writing to a throwaway file, preloaded with one favorite.
    static var preview: FavoritesStore {
        let store = FavoritesStore(
            fileURL: URL.temporaryDirectory.appending(path: "preview-favorites-\(UUID().uuidString).json")
        )
        store.add(.previewBedroom, iiifBaseURL: nil)
        return store
    }
}
