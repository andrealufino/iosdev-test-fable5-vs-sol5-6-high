//
//  ArticRequestTests.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Aperto


// MARK: - Request Construction

@Suite("ARTIC request construction")
struct ArticRequestTests {

    /// Extracts the query items of a request for inspection.
    ///
    /// - Parameter request: The request to inspect.
    /// - Returns: A dictionary of decoded query items.
    private func queryItems(of request: URLRequest) throws -> [String: String] {
        let url = try #require(request.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        var items: [String: String] = [:]
        for item in components.queryItems ?? [] {
            items[item.name] = item.value
        }
        return items
    }

    @Test("Search request targets the search endpoint with paging and filter")
    func searchRequestBasics() throws {
        let request = ArticArtworkProvider.searchRequest(query: "water lilies", page: 3)
        let url = try #require(request.url)

        #expect(url.host() == "api.artic.edu")
        #expect(url.path() == "/api/v1/artworks/search")

        let items = try queryItems(of: request)
        #expect(items["q"] == "water lilies")
        #expect(items["query[term][is_public_domain]"] == "true")
        #expect(items["page"] == "3")
        #expect(items["limit"] == String(ArticArtworkProvider.pageSize))
    }

    @Test("Search request asks only for the fields the list UI renders")
    func searchRequestFields() throws {
        let request = ArticArtworkProvider.searchRequest(query: nil, page: 1)
        let fields = try #require(try queryItems(of: request)["fields"])
            .components(separatedBy: ",")

        for expected in ["id", "title", "artist_display", "image_id", "thumbnail", "is_public_domain", "color"] {
            #expect(fields.contains(expected), "missing field \(expected)")
        }
    }

    @Test("Browse requests omit the q parameter", arguments: [nil, "", "   "])
    func browseOmitsQuery(query: String?) throws {
        let request = ArticArtworkProvider.searchRequest(query: query, page: 1)
        let items = try queryItems(of: request)
        #expect(items["q"] == nil)
    }

    @Test("Query text is percent-encoded and round-trips exactly")
    func queryEncoding() throws {
        let request = ArticArtworkProvider.searchRequest(query: "café & gärten?", page: 1)
        let absolute = try #require(request.url).absoluteString

        #expect(absolute.contains("caf%C3%A9"))
        #expect(!absolute.contains("café"))

        let items = try queryItems(of: request)
        #expect(items["q"] == "café & gärten?")
    }

    @Test("Detail request targets the artwork path with the full field set")
    func detailRequest() throws {
        let request = ArticArtworkProvider.detailRequest(artworkID: 129884)
        let url = try #require(request.url)

        #expect(url.path() == "/api/v1/artworks/129884")

        let fields = try #require(try queryItems(of: request)["fields"])
            .components(separatedBy: ",")
        for expected in ["description", "medium_display", "dimensions", "place_of_origin", "copyright_notice"] {
            #expect(fields.contains(expected), "missing field \(expected)")
        }
    }
}


// MARK: - Provider Behavior

@Suite("ARTIC provider behavior")
struct ArticProviderTests {

    /// Builds a provider whose transport returns the given payload with the
    /// given status, capturing the outgoing request.
    ///
    /// - Parameters:
    ///   - data: Response body.
    ///   - statusCode: HTTP status to simulate.
    ///   - onRequest: Callback receiving the outgoing request.
    /// - Returns: The configured provider.
    private func provider(
        returning data: Data,
        statusCode: Int = 200,
        onRequest: @escaping (URLRequest) -> Void = { _ in }
    ) -> ArticArtworkProvider {
        ArticArtworkProvider { request in
            onRequest(request)
            guard
                let url = request.url,
                let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
            else {
                throw URLError(.badURL)
            }
            return (data, response)
        }
    }

    @Test("Non-public-domain and malformed records never reach the UI")
    func publicDomainFiltering() async throws {
        var captured: URLRequest?
        let provider = provider(returning: Fixtures.searchResponse) { captured = $0 }

        let page = try await provider.artworks(matching: "bedroom", page: 1)

        #expect(captured == ArticArtworkProvider.searchRequest(query: "bedroom", page: 1))
        #expect(page.artworks.count == 1)
        #expect(page.artworks.first?.id == 28560)
        #expect(page.artworks.allSatisfy { $0.isPublicDomain })
    }

    @Test("Pagination metadata maps to hasMorePages")
    func paginationMapping() async throws {
        let firstPage = try await provider(returning: Fixtures.searchResponse)
            .artworks(matching: nil, page: 1)
        #expect(firstPage.currentPage == 1)
        #expect(firstPage.hasMorePages)
        #expect(firstPage.iiifBaseURL?.absoluteString == "https://www.artic.edu/iiif/2")

        let lastPage = try await provider(returning: Fixtures.lastPageResponse)
            .artworks(matching: nil, page: 2)
        #expect(lastPage.currentPage == 2)
        #expect(!lastPage.hasMorePages)
    }

    @Test("Detail responses carry the full record and the IIIF config")
    func detailParsing() async throws {
        let detail = try await provider(returning: Fixtures.detailResponse).artwork(withID: 129884)

        #expect(detail.artwork.id == 129884)
        #expect(detail.artwork.mediumDisplay == "Acrylic on canvas")
        #expect(detail.artwork.descriptionHTML?.contains("<p>") == true)
        #expect(detail.iiifBaseURL?.absoluteString == "https://www.artic.edu/iiif/2")
    }

    @Test("HTTP failures surface as httpFailure errors")
    func httpFailure() async throws {
        await #expect(throws: ArtworkProviderError.httpFailure(statusCode: 503)) {
            _ = try await provider(returning: Data(), statusCode: 503).artworks(matching: nil, page: 1)
        }
    }

    @Test("Undecodable bodies surface as decodingFailure errors")
    func decodingFailure() async throws {
        do {
            _ = try await provider(returning: Data("not json".utf8)).artworks(matching: nil, page: 1)
            Issue.record("expected decodingFailure")
        } catch let error as ArtworkProviderError {
            guard case .decodingFailure = error else {
                Issue.record("unexpected error \(error)")
                return
            }
        }
    }
}
