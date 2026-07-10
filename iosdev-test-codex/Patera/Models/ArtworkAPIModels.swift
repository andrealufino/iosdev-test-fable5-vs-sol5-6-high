//
//  ArtworkAPIModels.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

/// A page of normalized artworks and its server pagination metadata.
struct ArtworkPage: Sendable {
    let artworks: [Artwork]
    let currentPage: Int
    let totalPages: Int
}

/// The response envelope returned by the artwork search endpoint.
struct ArtworkSearchResponse: Decodable, Sendable {
    let pagination: PaginationDTO
    let data: [ArtworkDTO]
    let config: APIConfigurationDTO

    /// Converts the response into public-domain domain models.
    ///
    /// - Returns: A normalized page that excludes non-public-domain records.
    func normalizedPage() -> ArtworkPage {
        let baseURL = URL(string: config.iiifURL)
        let artworks = data
            .filter(\.isPublicDomain)
            .map { $0.normalized(imageBaseURL: baseURL) }
        return ArtworkPage(
            artworks: artworks,
            currentPage: pagination.currentPage,
            totalPages: pagination.totalPages
        )
    }
}

/// The response envelope returned by the artwork detail endpoint.
struct ArtworkDetailResponse: Decodable, Sendable {
    let data: ArtworkDTO
    let config: APIConfigurationDTO

    /// Converts the response into a domain model when it is public domain.
    ///
    /// - Returns: A normalized artwork, or `nil` for a non-public-domain record.
    func normalizedArtwork() -> Artwork? {
        guard data.isPublicDomain else { return nil }
        return data.normalized(imageBaseURL: URL(string: config.iiifURL))
    }
}

/// Search pagination metadata.
struct PaginationDTO: Decodable, Sendable {
    let totalPages: Int
    let currentPage: Int

    private enum CodingKeys: String, CodingKey {
        case totalPages = "total_pages"
        case currentPage = "current_page"
    }
}

/// API-level IIIF configuration.
struct APIConfigurationDTO: Decodable, Sendable {
    let iiifURL: String

    private enum CodingKeys: String, CodingKey {
        case iiifURL = "iiif_url"
    }
}

/// A permissive API transfer object that tolerates incomplete artwork metadata.
struct ArtworkDTO: Decodable, Sendable {
    let id: Int
    let title: String?
    let artistDisplay: String?
    let dateDisplay: String?
    let imageID: String?
    let thumbnail: ArtworkThumbnailDTO?
    let placeOfOrigin: String?
    let mediumDisplay: String?
    let dimensions: String?
    let description: String?
    let shortDescription: String?
    let isPublicDomain: Bool
    let copyrightNotice: String?
    let color: ArtworkColorDTO?

    private enum CodingKeys: String, CodingKey {
        case id
        case title
        case artistDisplay = "artist_display"
        case dateDisplay = "date_display"
        case imageID = "image_id"
        case thumbnail
        case placeOfOrigin = "place_of_origin"
        case mediumDisplay = "medium_display"
        case dimensions
        case description
        case shortDescription = "short_description"
        case isPublicDomain = "is_public_domain"
        case copyrightNotice = "copyright_notice"
        case color
    }

    /// Normalizes optional fields and strips markup before presentation.
    ///
    /// - Parameter imageBaseURL: The IIIF base URL returned with this response.
    /// - Returns: A persistable artwork domain model.
    func normalized(imageBaseURL: URL?) -> Artwork {
        Artwork(
            id: id,
            title: title?.nonEmpty ?? "Untitled",
            artistDisplay: artistDisplay?.nonEmpty,
            dateDisplay: dateDisplay?.nonEmpty,
            imageID: imageID?.nonEmpty,
            imageBaseURL: imageBaseURL,
            thumbnailAltText: thumbnail?.altText?.nonEmpty,
            thumbnailLQIP: thumbnail?.lowQualityImagePlaceholder?.nonEmpty,
            placeOfOrigin: placeOfOrigin?.nonEmpty,
            mediumDisplay: mediumDisplay?.nonEmpty,
            dimensions: dimensions?.nonEmpty,
            descriptionText: description?.plainTextFromHTML.nonEmpty,
            shortDescription: shortDescription?.plainTextFromHTML.nonEmpty,
            copyrightNotice: copyrightNotice?.nonEmpty,
            dominantColor: color?.normalized,
            isPublicDomain: isPublicDomain
        )
    }
}

/// Thumbnail metadata used for VoiceOver descriptions.
struct ArtworkThumbnailDTO: Decodable, Sendable {
    let altText: String?
    let lowQualityImagePlaceholder: String?

    private enum CodingKeys: String, CodingKey {
        case altText = "alt_text"
        case lowQualityImagePlaceholder = "lqip"
    }
}

/// API-level HSL color metadata.
struct ArtworkColorDTO: Decodable, Sendable {
    let hue: Double?
    let lightness: Double?
    let saturation: Double?

    private enum CodingKeys: String, CodingKey {
        case hue = "h"
        case lightness = "l"
        case saturation = "s"
    }

    /// A validated dominant color suitable for presentation.
    var normalized: ArtworkColor? {
        guard let hue, let lightness, let saturation,
              (0...360).contains(hue),
              (0...100).contains(lightness),
              (0...100).contains(saturation) else {
            return nil
        }
        return ArtworkColor(hue: hue, lightness: lightness, saturation: saturation)
    }
}
