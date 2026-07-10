//
//  Artwork.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - Artwork

/// A single artwork record from the Art Institute of Chicago collection.
///
/// Every field except ``id`` is optional or defaulted because the API frequently
/// returns partial records. The type is `nonisolated` so its `Codable`
/// conformance can be used by decoders and persistence code regardless of the
/// module's main-actor default isolation.
nonisolated struct Artwork: Identifiable, Hashable, Sendable {

    /// Stable identifier assigned by the museum.
    let id: Int
    /// Artwork title. Defaults to "Untitled" when the API omits it.
    var title: String
    /// Full artist attribution, potentially multiline (name, nationality, dates).
    var artistDisplay: String?
    /// Human-readable creation date, e.g. "1889" or "Chola period, about 12th century".
    var dateDisplay: String?
    /// IIIF image identifier. `nil` means the artwork has no image available.
    var imageID: String?
    /// Tiny inline preview plus image metadata.
    var thumbnail: Thumbnail?
    /// Country or culture of origin.
    var placeOfOrigin: String?
    /// Materials and technique, e.g. "Oil on canvas".
    var mediumDisplay: String?
    /// Physical dimensions as formatted text.
    var dimensions: String?
    /// Long-form description. Contains HTML markup — strip before display.
    var descriptionHTML: String?
    /// Short plain-text description.
    var shortDescription: String?
    /// Whether the artwork is in the public domain. Defaults to `false` so that
    /// records with missing licensing data are never shown by mistake.
    var isPublicDomain: Bool
    /// Copyright or licensing notice to display alongside the artwork.
    var copyrightNotice: String?
    /// Dominant color extracted by the museum from the artwork image.
    var color: DominantColor?


    // MARK: Derived Presentation Values

    /// First line of ``artistDisplay``, suitable for compact rows and cards.
    var artistName: String? {
        artistDisplay?
            .components(separatedBy: .newlines)
            .first?
            .trimmingCharacters(in: .whitespaces)
    }

    /// Width-to-height ratio of the artwork image, clamped so extreme panoramas
    /// or scrolls cannot degenerate the grid layout. Defaults to 4:5.
    var imageAspectRatio: Double {
        guard
            let width = thumbnail?.width,
            let height = thumbnail?.height,
            width > 0, height > 0
        else { return 0.8 }
        return min(max(Double(width) / Double(height), 0.6), 1.6)
    }
}


// MARK: - Artwork.Thumbnail

extension Artwork {

    /// Metadata about the artwork image, including a low-quality inline preview.
    nonisolated struct Thumbnail: Hashable, Sendable {
        /// Base64 `data:` URI of a few-pixel GIF, used as a loading placeholder.
        var lqip: String?
        /// Full image width in pixels.
        var width: Int?
        /// Full image height in pixels.
        var height: Int?
        /// Museum-provided alternative text for accessibility.
        var altText: String?
    }
}


// MARK: - DominantColor

/// Dominant color of an artwork image, expressed in HSL as returned by the API
/// (`h` in 0...360, `s` and `l` in 0...100).
nonisolated struct DominantColor: Hashable, Sendable {

    /// Hue in degrees, 0...360.
    var hue: Double
    /// Saturation percentage, 0...100.
    var saturation: Double
    /// Lightness percentage, 0...100.
    var lightness: Double
}


// MARK: - Codable

nonisolated extension Artwork: Codable {

    enum CodingKeys: String, CodingKey {
        case id
        case title
        case artistDisplay = "artist_display"
        case dateDisplay = "date_display"
        case imageID = "image_id"
        case thumbnail
        case placeOfOrigin = "place_of_origin"
        case mediumDisplay = "medium_display"
        case dimensions
        case descriptionHTML = "description"
        case shortDescription = "short_description"
        case isPublicDomain = "is_public_domain"
        case copyrightNotice = "copyright_notice"
        case color
    }

    /// Decodes an artwork tolerating null, missing, or type-mismatched fields.
    ///
    /// Only ``id`` is required; any other malformed field degrades to `nil`
    /// (or its documented default) instead of failing the whole record.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when the container or the `id` field is invalid.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int.self, forKey: .id)
        title = container.lenientDecode(String.self, forKey: .title) ?? "Untitled"
        artistDisplay = container.lenientDecode(String.self, forKey: .artistDisplay)
        dateDisplay = container.lenientDecode(String.self, forKey: .dateDisplay)
        imageID = container.lenientDecode(String.self, forKey: .imageID)
        thumbnail = container.lenientDecode(Thumbnail.self, forKey: .thumbnail)
        placeOfOrigin = container.lenientDecode(String.self, forKey: .placeOfOrigin)
        mediumDisplay = container.lenientDecode(String.self, forKey: .mediumDisplay)
        dimensions = container.lenientDecode(String.self, forKey: .dimensions)
        descriptionHTML = container.lenientDecode(String.self, forKey: .descriptionHTML)
        shortDescription = container.lenientDecode(String.self, forKey: .shortDescription)
        isPublicDomain = container.lenientDecode(Bool.self, forKey: .isPublicDomain) ?? false
        copyrightNotice = container.lenientDecode(String.self, forKey: .copyrightNotice)
        color = container.lenientDecode(DominantColor.self, forKey: .color)
    }
}

nonisolated extension Artwork.Thumbnail: Codable {

    enum CodingKeys: String, CodingKey {
        case lqip
        case width
        case height
        case altText = "alt_text"
    }

    /// Decodes thumbnail metadata tolerating any missing or malformed field.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when the keyed container itself is invalid.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lqip = container.lenientDecode(String.self, forKey: .lqip)
        width = container.lenientDecode(Int.self, forKey: .width)
        height = container.lenientDecode(Int.self, forKey: .height)
        altText = container.lenientDecode(String.self, forKey: .altText)
    }
}

nonisolated extension DominantColor: Codable {

    enum CodingKeys: String, CodingKey {
        case hue = "h"
        case saturation = "s"
        case lightness = "l"
    }
}


// MARK: - Lenient Decoding Helper

nonisolated extension KeyedDecodingContainer {

    /// Decodes an optional value, returning `nil` on missing keys, explicit
    /// nulls, and type mismatches alike.
    ///
    /// The ARTIC API occasionally returns unexpected types for metadata fields;
    /// a single bad field must not invalidate the whole record.
    ///
    /// - Parameters:
    ///   - type: The expected value type.
    ///   - key: The coding key to read.
    /// - Returns: The decoded value, or `nil` when absent or malformed.
    func lenientDecode<T: Decodable>(_ type: T.Type, forKey key: Key) -> T? {
        (try? decodeIfPresent(type, forKey: key)) ?? nil
    }
}
