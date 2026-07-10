//
//  Artwork.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

/// A public-domain artwork normalized for presentation and offline persistence.
struct Artwork: Codable, Hashable, Identifiable, Sendable {
    let id: Int
    let title: String
    let artistDisplay: String?
    let dateDisplay: String?
    let imageID: String?
    let imageBaseURL: URL?
    let thumbnailAltText: String?
    let thumbnailLQIP: String?
    let placeOfOrigin: String?
    let mediumDisplay: String?
    let dimensions: String?
    let descriptionText: String?
    let shortDescription: String?
    let copyrightNotice: String?
    let dominantColor: ArtworkColor?
    let isPublicDomain: Bool

    /// The preferred accessible label for the artwork image.
    var imageAccessibilityLabel: String {
        thumbnailAltText ?? "\(title) by \(artistDisplay ?? "unknown artist")"
    }

    /// The museum-recommended 843-point IIIF image URL.
    var imageURL: URL? {
        guard let imageID, let imageBaseURL else { return nil }
        return imageBaseURL
            .appending(path: imageID)
            .appending(path: "full")
            .appending(path: "843,")
            .appending(path: "0")
            .appending(path: "default.jpg")
    }

    /// The best available readable description.
    var preferredDescription: String? {
        descriptionText ?? shortDescription
    }

    /// Returns a copy updated with richer detail data.
    ///
    /// - Parameter updatedArtwork: The newer record returned by the detail endpoint.
    /// - Returns: The updated record when the identifiers match, otherwise this value.
    func merging(_ updatedArtwork: Artwork) -> Artwork {
        updatedArtwork.id == id ? updatedArtwork : self
    }
}

/// Dominant-color metadata supplied by the Art Institute of Chicago API.
struct ArtworkColor: Codable, Hashable, Sendable {
    let hue: Double
    let lightness: Double
    let saturation: Double
}
