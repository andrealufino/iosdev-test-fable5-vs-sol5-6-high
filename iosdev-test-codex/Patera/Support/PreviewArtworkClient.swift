//
//  PreviewArtworkClient.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

/// Deterministic preview-only artwork data.
struct PreviewArtworkClient: ArtworkClientProtocol {
    /// Returns sample artwork content without a network request.
    ///
    /// - Parameters:
    ///   - query: The ignored preview search term.
    ///   - page: The ignored preview page.
    /// - Returns: One page of preview artworks.
    func fetchArtworks(query: String, page: Int) async throws -> ArtworkPage {
        ArtworkPage(artworks: [Self.sample], currentPage: 1, totalPages: 1)
    }

    /// Returns the sample artwork for preview detail enrichment.
    ///
    /// - Parameter id: The ignored preview identifier.
    /// - Returns: The preview artwork.
    func fetchArtwork(id: Int) async throws -> Artwork {
        Self.sample
    }

    static let sample = Artwork(
        id: 28560,
        title: "The Bedroom",
        artistDisplay: "Vincent van Gogh",
        dateDisplay: "1889",
        imageID: nil,
        imageBaseURL: nil,
        thumbnailAltText: "A vividly painted bedroom.",
        thumbnailLQIP: nil,
        placeOfOrigin: "Arles",
        mediumDisplay: "Oil on canvas",
        dimensions: "73.6 × 92.3 cm",
        descriptionText: "A room imagined as a place of rest.",
        shortDescription: nil,
        copyrightNotice: nil,
        dominantColor: ArtworkColor(hue: 40, lightness: 34, saturation: 65),
        isPublicDomain: true
    )
}
