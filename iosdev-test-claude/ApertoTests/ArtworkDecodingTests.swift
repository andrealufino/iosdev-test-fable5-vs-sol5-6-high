//
//  ArtworkDecodingTests.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Aperto


// MARK: - Artwork Decoding

@Suite("Artwork decoding")
struct ArtworkDecodingTests {

    @Test("A complete search payload decodes every rendered field")
    func completePayload() throws {
        let response = try JSONDecoder().decode(ArticSearchResponse.self, from: Fixtures.searchResponse)
        let artwork = try #require(response.data.elements.first)

        #expect(artwork.id == 28560)
        #expect(artwork.title == "The Bedroom")
        #expect(artwork.artistDisplay == "Vincent van Gogh (Dutch, 1853–1890)")
        #expect(artwork.artistName == "Vincent van Gogh (Dutch, 1853–1890)")
        #expect(artwork.dateDisplay == "1889")
        #expect(artwork.imageID == "6644829f-f292-c5c4-a73c-0356a6fdbf0d")
        #expect(artwork.isPublicDomain)
        #expect(artwork.thumbnail?.width == 12614)
        #expect(artwork.thumbnail?.altText == "Painting of bedroom, blue walls, green window.")
        #expect(artwork.color == DominantColor(hue: 40, saturation: 65, lightness: 34))
    }

    @Test("A record with only an id decodes with safe defaults")
    func minimalPayload() throws {
        let artwork = try JSONDecoder().decode(Artwork.self, from: Fixtures.minimalArtwork)

        #expect(artwork.id == 5)
        #expect(artwork.title == "Untitled")
        #expect(artwork.artistDisplay == nil)
        #expect(artwork.imageID == nil)
        #expect(!artwork.isPublicDomain, "missing licensing data must never pass the public-domain gate")
        #expect(artwork.imageAspectRatio == 0.8)
    }

    @Test("Type-mismatched fields degrade to defaults instead of failing")
    func typeMismatchedPayload() throws {
        let artwork = try JSONDecoder().decode(Artwork.self, from: Fixtures.typeMismatchedArtwork)

        #expect(artwork.id == 6)
        #expect(artwork.title == "Untitled")
        #expect(artwork.artistDisplay == nil)
        #expect(artwork.thumbnail == nil)
        #expect(!artwork.isPublicDomain)
        #expect(artwork.color == nil)
    }

    @Test("Malformed records are dropped without losing their siblings")
    func lossyArray() throws {
        let response = try JSONDecoder().decode(ArticSearchResponse.self, from: Fixtures.searchResponse)

        #expect(response.data.elements.count == 2, "the string-id record must be dropped")
        #expect(response.data.elements.map(\.id) == [28560, 999])
    }

    @Test("The response envelope carries pagination and IIIF config")
    func envelope() throws {
        let response = try JSONDecoder().decode(ArticSearchResponse.self, from: Fixtures.searchResponse)

        #expect(response.pagination.currentPage == 1)
        #expect(response.pagination.totalPages == 3083)
        #expect(response.config?.iiifURL == "https://www.artic.edu/iiif/2")
    }

    @Test("Artworks survive an encode/decode round trip for persistence")
    func persistenceRoundTrip() throws {
        let original = try JSONDecoder().decode(ArticDetailResponse.self, from: Fixtures.detailResponse).data
        let reloaded = try JSONDecoder().decode(Artwork.self, from: JSONEncoder().encode(original))

        #expect(reloaded == original)
    }
}


// MARK: - HTML Stripping

@Suite("HTML stripping")
struct HTMLStrippingTests {

    @Test("Tags are removed and paragraphs become blank lines")
    func tagsAndParagraphs() {
        let html = "<p>First paragraph with <em>emphasis</em>.</p>\n<p>Second <a href=\"https://example.org\">link</a>.</p>"
        #expect(html.htmlStripped == "First paragraph with emphasis.\n\nSecond link.")
    }

    @Test("Named, decimal, and hex entities decode")
    func entities() {
        #expect("Arts &amp; Crafts".htmlStripped == "Arts & Crafts")
        #expect("she said &quot;yes&quot;".htmlStripped == "she said \"yes\"")
        #expect("1853&#8211;1890".htmlStripped == "1853–1890")
        #expect("it&#x27;s".htmlStripped == "it's")
        #expect("60 &times; 53 in.".htmlStripped == "60 × 53 in.")
    }

    @Test("Unknown entities and plain text pass through unharmed")
    func passthrough() {
        #expect("plain text".htmlStripped == "plain text")
        #expect("&unknown; stays".htmlStripped == "&unknown; stays")
    }

    @Test("Line breaks collapse and edges are trimmed")
    func whitespace() {
        let html = "<p>One</p><br><br/><p>Two</p>   "
        #expect(html.htmlStripped == "One\n\nTwo")
    }
}
