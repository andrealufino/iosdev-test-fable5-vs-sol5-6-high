//
//  ArtworkProvider.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - ArtworkProvider

/// Source of public-domain artworks.
///
/// The app depends on this protocol rather than on a concrete API client, so
/// stores can be exercised in tests and previews with deterministic providers.
protocol ArtworkProvider {

    /// Fetches one page of public-domain artworks.
    ///
    /// - Parameters:
    ///   - query: Free-text search query, or `nil` to browse the collection.
    ///   - page: 1-based page index.
    /// - Returns: A page of artworks filtered to public domain.
    /// - Throws: ``ArtworkProviderError`` or a transport error such as `URLError`.
    func artworks(matching query: String?, page: Int) async throws -> ArtworkPage

    /// Fetches the full record of a single artwork.
    ///
    /// - Parameter id: The museum identifier of the artwork.
    /// - Returns: The complete artwork record with its IIIF base URL.
    /// - Throws: ``ArtworkProviderError`` or a transport error such as `URLError`.
    func artwork(withID id: Int) async throws -> ArtworkDetail
}


// MARK: - ArtworkProviderError

/// Failures produced by an ``ArtworkProvider`` beyond plain transport errors.
nonisolated enum ArtworkProviderError: LocalizedError, Equatable {

    /// The server response was not an HTTP response.
    case invalidResponse
    /// The server answered with a non-success HTTP status code.
    case httpFailure(statusCode: Int)
    /// The response body could not be decoded. Carries a debug description.
    case decodingFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            "the museum service returned an unexpected response"
        case .httpFailure(let statusCode):
            "the museum service returned an error (code \(statusCode))"
        case .decodingFailure:
            "the museum data could not be read"
        }
    }

    var recoverySuggestion: String? {
        "please try again in a moment"
    }
}
