//
//  ArticResponses.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - ArticSearchResponse

/// Envelope of `GET /artworks/search` responses.
nonisolated struct ArticSearchResponse: nonisolated Decodable {

    /// Decoded artwork records. Malformed entries are dropped, not fatal.
    var data: LossyDecodableArray<Artwork>
    /// Paging information for the current result window.
    var pagination: ArticPagination
    /// API configuration, including the IIIF image service base URL.
    var config: ArticConfig?
}


// MARK: - ArticDetailResponse

/// Envelope of `GET /artworks/{id}` responses.
nonisolated struct ArticDetailResponse: nonisolated Decodable {

    /// The requested artwork record.
    var data: Artwork
    /// API configuration, including the IIIF image service base URL.
    var config: ArticConfig?
}


// MARK: - ArticPagination

/// Paging block shared by ARTIC list responses.
nonisolated struct ArticPagination: nonisolated Decodable {

    /// 1-based index of the returned page.
    var currentPage: Int
    /// Total number of pages available for the query.
    var totalPages: Int

    enum CodingKeys: String, CodingKey {
        case currentPage = "current_page"
        case totalPages = "total_pages"
    }

    /// Decodes pagination, defaulting to a single page when fields are missing
    /// so that a malformed block disables paging instead of failing the load.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when the keyed container itself is invalid.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        currentPage = container.lenientDecode(Int.self, forKey: .currentPage) ?? 1
        totalPages = container.lenientDecode(Int.self, forKey: .totalPages) ?? 1
    }
}


// MARK: - ArticConfig

/// The `config` block returned with every ARTIC response.
nonisolated struct ArticConfig: nonisolated Decodable {

    /// Base URL of the IIIF image service. Never hardcode this value; image
    /// URLs must always be derived from the API response.
    var iiifURL: String?

    enum CodingKeys: String, CodingKey {
        case iiifURL = "iiif_url"
    }
}


// MARK: - LossyDecodableArray

/// Array wrapper that skips elements failing to decode instead of throwing.
///
/// The ARTIC search index occasionally contains records that violate the
/// documented schema; a single bad record must not blank the whole page.
nonisolated struct LossyDecodableArray<Element: Decodable>: nonisolated Decodable {

    /// The elements that decoded successfully, in their original order.
    var elements: [Element]

    /// Placeholder that decodes successfully from any value, used to advance
    /// the unkeyed container past elements that failed to decode.
    private struct DiscardedElement: nonisolated Decodable {
        /// Reads nothing, so decoding succeeds for any JSON value.
        init(from decoder: Decoder) throws {}
    }

    /// Decodes the array, silently dropping malformed elements.
    ///
    /// - Parameter decoder: The decoder to read from.
    /// - Throws: `DecodingError` when the value is not an array at all.
    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        var decoded: [Element] = []
        while !container.isAtEnd {
            if let element = try? container.decode(Element.self) {
                decoded.append(element)
                continue
            }
            let indexBeforeSkip = container.currentIndex
            _ = try? container.decode(DiscardedElement.self)
            guard container.currentIndex > indexBeforeSkip else {
                // The container refused to advance; bail out rather than spin.
                break
            }
        }
        elements = decoded
    }
}
