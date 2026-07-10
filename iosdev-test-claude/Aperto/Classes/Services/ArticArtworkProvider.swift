//
//  ArticArtworkProvider.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - ArticArtworkProvider

/// ``ArtworkProvider`` backed by the official Art Institute of Chicago API.
///
/// Both browsing and searching go through `GET /artworks/search`, because it is
/// the only endpoint that can filter by `is_public_domain` server-side. Single
/// records come from `GET /artworks/{id}`, which returns the full field set.
struct ArticArtworkProvider: ArtworkProvider {

    /// Performs an HTTP exchange. Abstracted from `URLSession` so tests can
    /// capture requests and return canned responses deterministically.
    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    /// Number of artworks requested per page.
    static let pageSize = 20

    /// Fields requested for list results: only what cards and the grid render.
    /// The detail screen fetches the full set via ``detailFields``.
    static let listFields = [
        "id", "title", "artist_display", "date_display",
        "image_id", "thumbnail", "is_public_domain", "color",
    ]

    /// Fields requested for a single artwork: everything the detail screen shows.
    static let detailFields = listFields + [
        "place_of_origin", "medium_display", "dimensions",
        "description", "short_description", "copyright_notice",
    ]

    /// The ARTIC search index rejects result windows past 1000 records
    /// (Elasticsearch `from + size` limit), so paging stops at this page even
    /// when `total_pages` is larger.
    static let deepestReachablePage = 1000 / pageSize

    private let transport: Transport


    // MARK: Initialization

    /// Creates a provider that talks to the live API.
    ///
    /// - Parameter session: The session used for requests. Defaults to `.shared`.
    init(session: URLSession = .shared) {
        self.transport = { try await session.data(for: $0) }
    }

    /// Creates a provider with a custom transport. Intended for tests.
    ///
    /// - Parameter transport: Closure performing the HTTP exchange.
    init(transport: @escaping Transport) {
        self.transport = transport
    }


    // MARK: ArtworkProvider

    /// Fetches one page of public-domain artworks from `GET /artworks/search`.
    ///
    /// Records are filtered by `is_public_domain` both server-side (query
    /// parameter) and client-side (defense against index inconsistencies).
    ///
    /// - Parameters:
    ///   - query: Free-text search query, or `nil` to browse the collection.
    ///   - page: 1-based page index.
    /// - Returns: A page of public-domain artworks.
    /// - Throws: ``ArtworkProviderError`` for protocol failures, `URLError` for transport ones.
    func artworks(matching query: String?, page: Int) async throws -> ArtworkPage {
        let data = try await perform(Self.searchRequest(query: query, page: page))
        let response = try decode(ArticSearchResponse.self, from: data)
        let reachedEnd = response.pagination.currentPage >= response.pagination.totalPages
            || response.pagination.currentPage >= Self.deepestReachablePage
        return ArtworkPage(
            artworks: response.data.elements.filter(\.isPublicDomain),
            currentPage: response.pagination.currentPage,
            hasMorePages: !reachedEnd,
            iiifBaseURL: response.config?.iiifURL.flatMap(URL.init(string:))
        )
    }

    /// Fetches the full record of a single artwork from `GET /artworks/{id}`.
    ///
    /// - Parameter id: The museum identifier of the artwork.
    /// - Returns: The complete artwork record with its IIIF base URL.
    /// - Throws: ``ArtworkProviderError`` for protocol failures, `URLError` for transport ones.
    func artwork(withID id: Int) async throws -> ArtworkDetail {
        let data = try await perform(Self.detailRequest(artworkID: id))
        let response = try decode(ArticDetailResponse.self, from: data)
        return ArtworkDetail(
            artwork: response.data,
            iiifBaseURL: response.config?.iiifURL.flatMap(URL.init(string:))
        )
    }


    // MARK: Request Construction

    /// Builds the request for one page of the search endpoint.
    ///
    /// - Parameters:
    ///   - query: Free-text search query; `nil` or blank omits the `q` parameter.
    ///   - page: 1-based page index.
    /// - Returns: A ready-to-send GET request.
    static func searchRequest(query: String?, page: Int) -> URLRequest {
        var queryItems: [URLQueryItem] = []
        let trimmed = query?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmed.isEmpty {
            queryItems.append(URLQueryItem(name: "q", value: trimmed))
        }
        queryItems.append(contentsOf: [
            URLQueryItem(name: "query[term][is_public_domain]", value: "true"),
            URLQueryItem(name: "fields", value: listFields.joined(separator: ",")),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "limit", value: String(pageSize)),
        ])
        return request(path: "/api/v1/artworks/search", queryItems: queryItems)
    }

    /// Builds the request for a single artwork record.
    ///
    /// - Parameter artworkID: The museum identifier of the artwork.
    /// - Returns: A ready-to-send GET request.
    static func detailRequest(artworkID: Int) -> URLRequest {
        request(
            path: "/api/v1/artworks/\(artworkID)",
            queryItems: [URLQueryItem(name: "fields", value: detailFields.joined(separator: ","))]
        )
    }

    /// Assembles a GET request against the ARTIC API host.
    ///
    /// - Parameters:
    ///   - path: Absolute URL path, starting with `/api/v1`.
    ///   - queryItems: Query parameters to append.
    /// - Returns: The assembled request.
    private static func request(path: String, queryItems: [URLQueryItem]) -> URLRequest {
        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.artic.edu"
        components.path = path
        components.queryItems = queryItems
        guard let url = components.url else {
            // Components are built exclusively from constants and encoded query
            // items above, so this can only fire on a programming error.
            preconditionFailure("ARTIC URL components must always compose a valid URL")
        }
        return URLRequest(url: url)
    }


    // MARK: Private Methods

    /// Executes a request and validates the HTTP envelope.
    ///
    /// - Parameter request: The request to send.
    /// - Returns: The response body.
    /// - Throws: ``ArtworkProviderError`` on non-HTTP or non-2xx responses,
    ///   `URLError` on transport failures.
    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await transport(request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ArtworkProviderError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw ArtworkProviderError.httpFailure(statusCode: httpResponse.statusCode)
        }
        return data
    }

    /// Decodes a response body, mapping any decoder failure to a domain error.
    ///
    /// - Parameters:
    ///   - type: The expected top-level type.
    ///   - data: The response body.
    /// - Returns: The decoded value.
    /// - Throws: ``ArtworkProviderError/decodingFailure(_:)`` on any decode error.
    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw ArtworkProviderError.decodingFailure(String(describing: error))
        }
    }
}
