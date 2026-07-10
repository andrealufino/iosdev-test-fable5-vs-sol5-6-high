//
//  TestSupport.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

@testable import Aperto


// MARK: - Artwork Stubs

extension Artwork {

    /// Builds a minimal public-domain artwork for store tests.
    ///
    /// - Parameters:
    ///   - id: The artwork identifier.
    ///   - title: Optional title override.
    /// - Returns: A stub artwork.
    static func stub(id: Int, title: String? = nil) -> Artwork {
        Artwork(
            id: id,
            title: title ?? "Artwork \(id)",
            artistDisplay: "Artist \(id)",
            dateDisplay: "1900",
            imageID: "image-\(id)",
            thumbnail: nil,
            placeOfOrigin: nil,
            mediumDisplay: nil,
            dimensions: nil,
            descriptionHTML: nil,
            shortDescription: nil,
            isPublicDomain: true,
            copyrightNotice: nil,
            color: nil
        )
    }
}

extension ArtworkPage {

    /// Builds a page of stub artworks.
    ///
    /// - Parameters:
    ///   - ids: Identifiers of the artworks in the page.
    ///   - currentPage: 1-based page index.
    ///   - hasMorePages: Whether more pages follow.
    /// - Returns: A stub page.
    static func stub(ids: [Int], currentPage: Int = 1, hasMorePages: Bool = false) -> ArtworkPage {
        ArtworkPage(
            artworks: ids.map { .stub(id: $0) },
            currentPage: currentPage,
            hasMorePages: hasMorePages,
            iiifBaseURL: URL(string: "https://images.example.org/iiif/2")
        )
    }
}


// MARK: - StubArtworkProvider

/// ``ArtworkProvider`` with pluggable behavior per test.
final class StubArtworkProvider: ArtworkProvider {

    /// Handler backing ``artworks(matching:page:)``.
    var artworksHandler: (String?, Int) async throws -> ArtworkPage = { _, _ in
        .stub(ids: [])
    }

    /// Handler backing ``artwork(withID:)``.
    var artworkHandler: (Int) async throws -> ArtworkDetail = { id in
        ArtworkDetail(artwork: .stub(id: id), iiifBaseURL: nil)
    }

    func artworks(matching query: String?, page: Int) async throws -> ArtworkPage {
        try await artworksHandler(query, page)
    }

    func artwork(withID id: Int) async throws -> ArtworkDetail {
        try await artworkHandler(id)
    }
}


// MARK: - RequestGate

/// Deterministic interleaving of concurrent provider requests.
///
/// Tests park requests on a continuation keyed by query, then release them in
/// the exact order the scenario requires. All members run on the main actor
/// (the module default), so registration and fulfillment cannot race.
final class RequestGate {

    private var pending: [String: CheckedContinuation<ArtworkPage, Error>] = [:]
    private var requestWaiters: [String: CheckedContinuation<Void, Never>] = [:]

    /// Parks a provider request until the test fulfills it.
    ///
    /// - Parameter key: Gate key, typically the query string.
    /// - Returns: The page provided by ``fulfill(_:with:)``.
    /// - Throws: The error provided by ``fulfill(_:with:)``.
    func respondToRequest(for key: String) async throws -> ArtworkPage {
        requestWaiters.removeValue(forKey: key)?.resume()
        return try await withCheckedThrowingContinuation { continuation in
            pending[key] = continuation
        }
    }

    /// Suspends the test until the request with the given key has been parked.
    ///
    /// - Parameter key: Gate key to wait for.
    func awaitRequest(for key: String) async {
        guard pending[key] == nil else { return }
        await withCheckedContinuation { continuation in
            requestWaiters[key] = continuation
        }
    }

    /// Releases a parked request with the given outcome.
    ///
    /// - Parameters:
    ///   - key: Gate key of the parked request.
    ///   - result: Page or error to deliver.
    func fulfill(_ key: String, with result: Result<ArtworkPage, Error>) {
        pending.removeValue(forKey: key)?.resume(with: result)
    }
}


// MARK: - Temporary Files

/// Returns a unique file URL inside the temporary directory.
///
/// - Parameter name: Base name for the file.
/// - Returns: A URL that no other test run uses.
func temporaryFileURL(name: String) -> URL {
    URL.temporaryDirectory.appending(path: "\(name)-\(UUID().uuidString).json")
}
