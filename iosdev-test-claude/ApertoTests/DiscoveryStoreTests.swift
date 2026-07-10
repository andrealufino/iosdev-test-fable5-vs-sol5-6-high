//
//  DiscoveryStoreTests.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Testing

@testable import Aperto


// MARK: - Discovery Store

@Suite("Discovery store")
struct DiscoveryStoreTests {

    @Test("The initial load publishes content and pagination state")
    func initialLoad() async {
        let provider = StubArtworkProvider()
        provider.artworksHandler = { query, page in
            #expect(query == nil)
            #expect(page == 1)
            return .stub(ids: [1, 2, 3], currentPage: 1, hasMorePages: true)
        }
        let store = DiscoveryStore(provider: provider)

        await store.loadInitialContent()

        #expect(store.phase == .content)
        #expect(store.artworks.map(\.id) == [1, 2, 3])
        #expect(store.hasMorePages)
        #expect(!store.isShowingCachedContent)
    }

    @Test("A failed first launch falls back to the offline snapshot")
    func offlineFallback() async {
        let cache = DiscoveryCache(fileURL: temporaryFileURL(name: "discovery"))
        cache.save(DiscoverySnapshot(
            artworks: [.stub(id: 7), .stub(id: 8)],
            iiifBaseURL: URL(string: "https://www.artic.edu/iiif/2")
        ))
        let provider = StubArtworkProvider()
        provider.artworksHandler = { _, _ in throw URLError(.notConnectedToInternet) }
        let store = DiscoveryStore(provider: provider, cache: cache)

        await store.loadInitialContent()

        #expect(store.phase == .content)
        #expect(store.isShowingCachedContent)
        #expect(store.artworks.map(\.id) == [7, 8])
        #expect(!store.hasMorePages, "cached content must not paginate")
    }

    @Test("A failed first launch with no snapshot fails explicitly")
    func failureWithoutCache() async {
        let provider = StubArtworkProvider()
        provider.artworksHandler = { _, _ in throw URLError(.notConnectedToInternet) }
        let store = DiscoveryStore(provider: provider, cache: DiscoveryCache(fileURL: temporaryFileURL(name: "discovery")))

        await store.loadInitialContent()

        guard case .failed = store.phase else {
            Issue.record("expected failed phase, got \(store.phase)")
            return
        }
        #expect(store.artworks.isEmpty)
    }

    @Test("A failed refresh preserves the content that is already visible")
    func failedRefreshPreservesContent() async {
        let provider = StubArtworkProvider()
        provider.artworksHandler = { _, _ in .stub(ids: [1, 2, 3]) }
        let store = DiscoveryStore(provider: provider)
        await store.loadInitialContent()

        provider.artworksHandler = { _, _ in throw URLError(.timedOut) }
        await store.refresh()

        #expect(store.phase == .content)
        #expect(store.artworks.map(\.id) == [1, 2, 3], "content must survive the failed refresh")
        #expect(store.refreshErrorMessage != nil)

        // A later successful refresh clears the warning.
        provider.artworksHandler = { _, _ in .stub(ids: [4]) }
        await store.refresh()
        #expect(store.refreshErrorMessage == nil)
        #expect(store.artworks.map(\.id) == [4])
    }

    @Test("Stale search responses never overwrite newer results")
    func staleSearchSuppression() async {
        let gate = RequestGate()
        let provider = StubArtworkProvider()
        provider.artworksHandler = { query, _ in
            try await gate.respondToRequest(for: query ?? "")
        }
        let store = DiscoveryStore(provider: provider)

        let monetTask = Task { await store.search(for: "monet") }
        await gate.awaitRequest(for: "monet")

        let degasTask = Task { await store.search(for: "degas") }
        await gate.awaitRequest(for: "degas")

        // The newer request completes first; the older one lands afterwards.
        gate.fulfill("degas", with: .success(.stub(ids: [20, 21])))
        await degasTask.value
        gate.fulfill("monet", with: .success(.stub(ids: [10, 11])))
        await monetTask.value

        #expect(store.activeQuery == "degas")
        #expect(store.artworks.map(\.id) == [20, 21], "the stale monet response must be discarded")
        #expect(store.phase == .content)
    }

    @Test("Pagination appends the next page and drops duplicate records")
    func paginationAppendsAndDeduplicates() async {
        let provider = StubArtworkProvider()
        provider.artworksHandler = { _, page in
            switch page {
            case 1: .stub(ids: [1, 2, 3], currentPage: 1, hasMorePages: true)
            default: .stub(ids: [3, 4], currentPage: 2, hasMorePages: false)
            }
        }
        let store = DiscoveryStore(provider: provider)
        await store.loadInitialContent()

        await store.loadMoreContent()

        #expect(store.artworks.map(\.id) == [1, 2, 3, 4], "the duplicate id 3 must appear once")
        #expect(!store.hasMorePages)
        #expect(!store.isLoadingMore)
    }

    @Test("Clearing the search returns to browsing")
    func clearedSearchReturnsToBrowse() async {
        let provider = StubArtworkProvider()
        provider.artworksHandler = { query, _ in
            query == nil ? .stub(ids: [1]) : .stub(ids: [99])
        }
        let store = DiscoveryStore(provider: provider)
        await store.loadInitialContent()

        await store.search(for: "degas")
        #expect(store.artworks.map(\.id) == [99])

        await store.search(for: "  ")
        #expect(store.activeQuery.isEmpty)
        #expect(store.artworks.map(\.id) == [1])
    }
}
