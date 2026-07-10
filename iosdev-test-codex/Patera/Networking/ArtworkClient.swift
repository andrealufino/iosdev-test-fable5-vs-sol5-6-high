//
//  ArtworkClient.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

/// Fetches artwork search pages and individual artwork details.
protocol ArtworkClientProtocol: Sendable {
    /// Fetches one page of public-domain artworks.
    ///
    /// - Parameters:
    ///   - query: The optional free-text search term.
    ///   - page: The one-based page number.
    /// - Returns: A normalized artwork page.
    /// - Throws: `ArtworkClientError` when the request or response is invalid.
    func fetchArtworks(query: String, page: Int) async throws -> ArtworkPage

    /// Fetches a single public-domain artwork.
    ///
    /// - Parameter id: The artwork identifier.
    /// - Returns: A normalized artwork.
    /// - Throws: `ArtworkClientError` when the request fails or the record is not public domain.
    func fetchArtwork(id: Int) async throws -> Artwork
}

/// Builds requests for the Art Institute of Chicago public API.
struct ArtworkRequestFactory: Sendable {
    static let baseURL = URL(string: "https://api.artic.edu/api/v1")
        ?? URL(fileURLWithPath: "/api/v1")
    static let fields = [
        "id", "title", "artist_display", "date_display", "image_id", "thumbnail",
        "place_of_origin", "medium_display", "dimensions", "description",
        "short_description", "is_public_domain", "copyright_notice", "color"
    ].joined(separator: ",")

    /// Creates a search request with encoded filters and only required fields.
    ///
    /// - Parameters:
    ///   - query: The optional free-text search term.
    ///   - page: The one-based page number.
    /// - Returns: A configured URL request.
    /// - Throws: `ArtworkClientError.invalidRequest` when URL construction fails.
    func makeSearchRequest(query: String, page: Int) throws -> URLRequest {
        var components = URLComponents(
            url: Self.baseURL.appending(path: "artworks/search"),
            resolvingAgainstBaseURL: false
        )
        var queryItems = [
            URLQueryItem(name: "page", value: String(max(page, 1))),
            URLQueryItem(name: "limit", value: "18"),
            URLQueryItem(name: "fields", value: Self.fields),
            URLQueryItem(name: "query[term][is_public_domain]", value: "true")
        ]
        if let query = query.nonEmpty {
            queryItems.append(URLQueryItem(name: "q", value: query))
        }
        components?.queryItems = queryItems
        guard let url = components?.url else {
            throw ArtworkClientError.invalidRequest
        }
        return URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 20)
    }

    /// Creates a detail request for one artwork.
    ///
    /// - Parameter id: The artwork identifier.
    /// - Returns: A configured URL request.
    func makeDetailRequest(id: Int) -> URLRequest {
        let url = Self.baseURL.appending(path: "artworks/\(id)")
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "fields", value: Self.fields)]
        return URLRequest(
            url: components?.url ?? url,
            cachePolicy: .returnCacheDataElseLoad,
            timeoutInterval: 20
        )
    }
}

/// A URLSession-backed implementation of the artwork API contract.
struct ArtworkClient: ArtworkClientProtocol, Sendable {
    private let session: URLSession
    private let requestFactory: ArtworkRequestFactory
    private let decoder: JSONDecoder

    /// Creates a client with injectable networking components.
    ///
    /// - Parameters:
    ///   - session: The URL session used for requests.
    ///   - requestFactory: The request builder.
    init(
        session: URLSession = .shared,
        requestFactory: ArtworkRequestFactory = ArtworkRequestFactory()
    ) {
        self.session = session
        self.requestFactory = requestFactory
        decoder = JSONDecoder()
    }

    /// Fetches one page of public-domain artworks.
    ///
    /// - Parameters:
    ///   - query: The optional free-text search term.
    ///   - page: The one-based page number.
    /// - Returns: A normalized artwork page.
    /// - Throws: `ArtworkClientError` when loading or decoding fails.
    func fetchArtworks(query: String, page: Int) async throws -> ArtworkPage {
        let request = try requestFactory.makeSearchRequest(query: query, page: page)
        let data = try await responseData(for: request)
        do {
            return try decoder.decode(ArtworkSearchResponse.self, from: data).normalizedPage()
        } catch {
            throw ArtworkClientError.invalidResponse
        }
    }

    /// Fetches a single public-domain artwork.
    ///
    /// - Parameter id: The artwork identifier.
    /// - Returns: A normalized artwork.
    /// - Throws: `ArtworkClientError` when loading, decoding, or domain validation fails.
    func fetchArtwork(id: Int) async throws -> Artwork {
        let data = try await responseData(for: requestFactory.makeDetailRequest(id: id))
        do {
            let response = try decoder.decode(ArtworkDetailResponse.self, from: data)
            guard let artwork = response.normalizedArtwork() else {
                throw ArtworkClientError.notPublicDomain
            }
            return artwork
        } catch let error as ArtworkClientError {
            throw error
        } catch {
            throw ArtworkClientError.invalidResponse
        }
    }

    /// Validates an HTTP response and returns its data.
    ///
    /// - Parameter request: The request to execute.
    /// - Returns: The received response body.
    /// - Throws: `ArtworkClientError.server` for non-success responses.
    private func responseData(for request: URLRequest) async throws -> Data {
        do {
            let (data, response) = try await session.data(for: request)
            guard let response = response as? HTTPURLResponse,
                  (200...299).contains(response.statusCode) else {
                throw ArtworkClientError.server
            }
            return data
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as ArtworkClientError {
            throw error
        } catch {
            throw ArtworkClientError.connection
        }
    }
}

/// Recoverable failures exposed by the artwork client.
enum ArtworkClientError: LocalizedError, Sendable {
    case invalidRequest
    case connection
    case server
    case invalidResponse
    case notPublicDomain

    /// A concise user-facing failure description.
    var errorDescription: String? {
        switch self {
        case .invalidRequest: "The request could not be prepared."
        case .connection: "Patera could not reach the collection."
        case .server: "The collection is temporarily unavailable."
        case .invalidResponse: "The collection returned unreadable data."
        case .notPublicDomain: "This artwork is not available for public-domain browsing."
        }
    }

    /// A user-facing recovery suggestion.
    var recoverySuggestion: String? {
        "Check your connection and try again."
    }
}
