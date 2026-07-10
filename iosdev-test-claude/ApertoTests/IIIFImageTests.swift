//
//  IIIFImageTests.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Aperto


// MARK: - IIIF URL Construction

@Suite("IIIF image URL construction")
struct IIIFImageTests {

    private let baseURL = URL(string: "https://www.artic.edu/iiif/2")

    @Test("URLs follow the museum's recommended sizing pattern")
    func standardWidth() throws {
        let url = IIIFImage.url(
            baseURL: try #require(baseURL),
            imageID: "6644829f-f292-c5c4-a73c-0356a6fdbf0d",
            width: .standard
        )

        #expect(
            url?.absoluteString
                == "https://www.artic.edu/iiif/2/6644829f-f292-c5c4-a73c-0356a6fdbf0d/full/843,/0/default.jpg"
        )
    }

    @Test("Thumbnail width uses the smaller rendition")
    func thumbnailWidth() throws {
        let url = IIIFImage.url(baseURL: try #require(baseURL), imageID: "abc", width: .thumbnail)
        #expect(url?.absoluteString == "https://www.artic.edu/iiif/2/abc/full/400,/0/default.jpg")
    }

    @Test("A trailing slash on the base URL does not double up")
    func trailingSlash() throws {
        let slashed = try #require(URL(string: "https://www.artic.edu/iiif/2/"))
        let url = IIIFImage.url(baseURL: slashed, imageID: "abc", width: .standard)
        #expect(url?.absoluteString == "https://www.artic.edu/iiif/2/abc/full/843,/0/default.jpg")
    }

    @Test("An empty image identifier yields no URL")
    func emptyImageID() throws {
        #expect(IIIFImage.url(baseURL: try #require(baseURL), imageID: "", width: .standard) == nil)
    }

    @Test("The artwork convenience requires both an image and a base URL")
    func artworkConvenience() throws {
        var artwork = Artwork.stub(id: 1)
        #expect(artwork.imageURL(iiifBaseURL: baseURL, width: .standard) != nil)
        #expect(artwork.imageURL(iiifBaseURL: nil, width: .standard) == nil)

        artwork.imageID = nil
        #expect(artwork.imageURL(iiifBaseURL: baseURL, width: .standard) == nil)
    }
}
