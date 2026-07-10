//
//  GalleryStore.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Observation

/// Explicit top-level loading phases for the discovery experience.
enum GalleryPhase: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case empty
    case failed(message: String)
}

/// Coordinates discovery state, search cancellation, pagination, and offline cache.
@MainActor
@Observable
final class GalleryStore {
    private(set) var artworks: [Artwork]
    private(set) var phase: GalleryPhase
    private(set) var isRefreshing = false
    private(set) var isSearching = false
    private(set) var isLoadingNextPage = false
    private(set) var transientMessage: String?
    var searchQuery = ""

    private let client: any ArtworkClientProtocol
    private let cache: JSONFileStorage<[Artwork]>
    private var currentPage = 0
    private var totalPages = 1
    private var activeRequestID = UUID()
    private var searchTask: Task<Void, Never>?
    private var hasStartedInitialLoad = false

    /// Creates a gallery store and restores cached discovery records when available.
    ///
    /// - Parameters:
    ///   - client: The artwork API dependency.
    ///   - cache: Storage for the latest unfiltered discovery results.
    init(
        client: any ArtworkClientProtocol = ArtworkClient(),
        cache: JSONFileStorage<[Artwork]> = .applicationSupport(filename: "discovery-cache.json")
    ) {
        self.client = client
        self.cache = cache
        do {
            let cachedArtworks = try cache.load() ?? []
            artworks = cachedArtworks
            phase = cachedArtworks.isEmpty ? .idle : .loaded
            transientMessage = nil
        } catch {
            artworks = []
            phase = .idle
            transientMessage = "Offline content could not be restored."
        }
    }

    /// Loads the initial discovery page once.
    func loadInitialContent() async {
        guard !hasStartedInitialLoad else { return }
        hasStartedInitialLoad = true
        await replaceContent(for: searchQuery, showsRefreshIndicator: false)
    }

    /// Debounces a new free-text query and suppresses stale responses.
    ///
    /// - Parameter query: The user-entered search text.
    func search(for query: String) {
        searchQuery = query
        searchTask?.cancel()
        let expectedQuery = query
        searchTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                await self?.replaceContent(for: expectedQuery, showsRefreshIndicator: false)
            } catch {
                return
            }
        }
    }

    /// Reloads the current query while preserving visible content on failure.
    func refresh() async {
        await replaceContent(for: searchQuery, showsRefreshIndicator: true)
    }

    /// Loads the next page when one exists and merges unique artwork records.
    func loadNextPage() async {
        guard !isLoadingNextPage, currentPage < totalPages, phase == .loaded else { return }
        isLoadingNextPage = true
        defer { isLoadingNextPage = false }
        let expectedQuery = searchQuery
        do {
            let page = try await client.fetchArtworks(query: expectedQuery, page: currentPage + 1)
            guard expectedQuery == searchQuery else { return }
            let existingIDs = Set(artworks.map(\.id))
            artworks.append(contentsOf: page.artworks.filter { !existingIDs.contains($0.id) })
            currentPage = page.currentPage
            totalPages = page.totalPages
            transientMessage = nil
            saveCacheIfNeeded(for: expectedQuery)
        } catch is CancellationError {
            return
        } catch {
            transientMessage = error.localizedDescription
        }
    }

    /// Fetches richer detail metadata and updates visible and cached snapshots.
    ///
    /// - Parameter artwork: The existing artwork to enrich.
    /// - Returns: The updated artwork, or the existing value after a recoverable failure.
    func detailedArtwork(for artwork: Artwork) async -> Artwork {
        do {
            let updatedArtwork = try await client.fetchArtwork(id: artwork.id)
            if let index = artworks.firstIndex(where: { $0.id == updatedArtwork.id }) {
                artworks[index] = updatedArtwork
                saveCacheIfNeeded(for: searchQuery)
            }
            return updatedArtwork
        } catch {
            return artwork
        }
    }

    /// Clears a dismissible message after it has been presented.
    func clearTransientMessage() {
        transientMessage = nil
    }

    /// Replaces discovery content for a query if the response is still current.
    ///
    /// - Parameters:
    ///   - query: The query snapshot attached to the request.
    ///   - showsRefreshIndicator: Whether pull-to-refresh initiated the request.
    private func replaceContent(for query: String, showsRefreshIndicator: Bool) async {
        let requestID = UUID()
        activeRequestID = requestID
        transientMessage = nil
        if showsRefreshIndicator {
            isRefreshing = true
        } else if artworks.isEmpty {
            phase = .loading
        } else {
            isSearching = true
        }
        defer {
            if activeRequestID == requestID {
                isRefreshing = false
                isSearching = false
            }
        }

        do {
            let page = try await client.fetchArtworks(query: query, page: 1)
            guard activeRequestID == requestID, query == searchQuery else { return }
            artworks = page.artworks
            currentPage = page.currentPage
            totalPages = page.totalPages
            phase = artworks.isEmpty ? .empty : .loaded
            saveCacheIfNeeded(for: query)
        } catch is CancellationError {
            return
        } catch {
            guard activeRequestID == requestID else { return }
            if artworks.isEmpty {
                phase = .failed(message: error.localizedDescription)
            } else {
                phase = .loaded
                transientMessage = error.localizedDescription
            }
        }
    }

    /// Saves unfiltered discovery content for a useful offline launch.
    ///
    /// - Parameter query: The query associated with the visible content.
    private func saveCacheIfNeeded(for query: String) {
        guard query.nonEmpty == nil else { return }
        do {
            try cache.save(artworks)
        } catch {
            transientMessage = "Results loaded, but offline storage could not be updated."
        }
    }
}
