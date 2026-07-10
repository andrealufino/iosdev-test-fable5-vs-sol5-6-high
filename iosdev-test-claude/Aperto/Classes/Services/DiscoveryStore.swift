//
//  DiscoveryStore.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation
import Observation


// MARK: - DiscoveryStore

/// Owns the state of the Discover screen: the browsable collection, the active
/// search, pagination, and the offline fallback.
///
/// Loading and error states are modeled explicitly through ``Phase`` plus the
/// dedicated ``isLoadingMore``, ``isShowingCachedContent`` and
/// ``refreshErrorMessage`` flags, so views never infer state from side effects.
///
/// Stale responses are suppressed with a private generation counter: every
/// full load bumps it, and responses arriving for an older generation are
/// discarded. This works together with SwiftUI's `.task(id:)` cancellation —
/// the counter is the safety net for responses that were already in flight.
@Observable
final class DiscoveryStore {

    /// Top-level state of the Discover screen.
    enum Phase: Equatable {
        /// First load (or a new search) is in flight and nothing is shown yet.
        case loading
        /// Content is available; it may be empty for a search with no results.
        case content
        /// Nothing could be loaded, not even from the offline cache.
        case failed(message: String)
    }

    /// Number of leading artworks considered when picking the daily highlight.
    private static let featuredPoolSize = 12


    // MARK: State

    /// All loaded artworks for the active query, in API order.
    private(set) var artworks: [Artwork] = []
    /// Top-level screen state.
    private(set) var phase: Phase = .loading
    /// The query the current content belongs to. Empty string means browsing.
    private(set) var activeQuery = ""
    /// Whether a pagination request is in flight.
    private(set) var isLoadingMore = false
    /// Whether another page can be requested.
    private(set) var hasMorePages = false
    /// Whether the current content comes from the offline snapshot.
    private(set) var isShowingCachedContent = false
    /// Non-destructive failure message: content is still valid, but the last
    /// refresh or pagination attempt failed.
    private(set) var refreshErrorMessage: String?
    /// IIIF base URL from the most recent API response.
    private(set) var iiifBaseURL: URL?


    // MARK: Dependencies

    private let provider: any ArtworkProvider
    private let cache: DiscoveryCache?
    private var currentPage = 0
    private var generation = 0


    // MARK: Initialization

    /// Creates a store.
    ///
    /// - Parameters:
    ///   - provider: Source of artworks.
    ///   - cache: Optional offline snapshot store for the first browse page.
    init(provider: any ArtworkProvider, cache: DiscoveryCache? = nil) {
        self.provider = provider
        self.cache = cache
    }


    // MARK: Computed Properties

    /// The artwork highlighted at the top of the Discover screen.
    ///
    /// Picked deterministically from the first loaded artworks with an image,
    /// rotating with the day of the year so the highlight changes daily without
    /// extra requests. Hidden while a search is active.
    var featuredArtwork: Artwork? {
        guard activeQuery.isEmpty, phase == .content else { return nil }
        let candidates = artworks.prefix(Self.featuredPoolSize).filter { $0.imageID != nil }
        guard !candidates.isEmpty else { return nil }
        let dayOfYear = Calendar.current.ordinality(of: .day, in: .year, for: .now) ?? 1
        return candidates[dayOfYear % candidates.count]
    }

    /// The artworks shown in the grid: everything except the featured one.
    var collection: [Artwork] {
        guard let featuredArtwork else { return artworks }
        return artworks.filter { $0.id != featuredArtwork.id }
    }


    // MARK: Public Methods

    /// Performs the first load of the browse collection.
    ///
    /// Safe to call repeatedly (e.g. from a re-fired `.task`): it only acts
    /// while the store is still in its pristine loading state.
    func loadInitialContent() async {
        guard phase == .loading, artworks.isEmpty, generation == 0 else { return }
        await load(query: "", preservingContentOnFailure: false)
    }

    /// Replaces the content with results for a new query.
    ///
    /// An empty or whitespace-only query returns to browsing. Repeating the
    /// active query is a no-op so debounced callers don't cause reloads.
    ///
    /// - Parameter query: The free-text query typed by the user.
    func search(for query: String) async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed != activeQuery else { return }
        await load(query: trimmed, preservingContentOnFailure: false)
    }

    /// Reloads the first page of the active query, keeping current content
    /// visible if the reload fails.
    func refresh() async {
        await load(query: activeQuery, preservingContentOnFailure: true)
    }

    /// Retries after a full failure, showing the loading state again.
    func retry() async {
        await load(query: activeQuery, preservingContentOnFailure: false)
    }

    /// Loads the next page and appends it to the current content.
    ///
    /// Duplicate records returned by the API across page boundaries are
    /// dropped to keep identifiers unique and ordering stable.
    func loadMoreContent() async {
        guard phase == .content, hasMorePages, !isLoadingMore, !isShowingCachedContent else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }
        let requestGeneration = generation
        do {
            let page = try await provider.artworks(
                matching: activeQuery.isEmpty ? nil : activeQuery,
                page: currentPage + 1
            )
            guard requestGeneration == generation else { return }
            let knownIDs = Set(artworks.map(\.id))
            artworks.append(contentsOf: page.artworks.filter { !knownIDs.contains($0.id) })
            currentPage = page.currentPage
            hasMorePages = page.hasMorePages
        } catch {
            guard requestGeneration == generation, !isCancellation(error) else { return }
            refreshErrorMessage = friendlyMessage(for: error)
        }
    }


    // MARK: Private Methods

    /// Loads the first page for a query and replaces the content on success.
    ///
    /// - Parameters:
    ///   - query: The query to load. Empty string browses the collection.
    ///   - preservingContentOnFailure: When `true` (refresh), a failure keeps
    ///     the current content and only surfaces ``refreshErrorMessage``.
    private func load(query: String, preservingContentOnFailure: Bool) async {
        generation += 1
        let requestGeneration = generation
        activeQuery = query
        refreshErrorMessage = nil
        if !preservingContentOnFailure {
            phase = .loading
            artworks = []
            currentPage = 0
            hasMorePages = false
            isShowingCachedContent = false
        }
        do {
            let page = try await provider.artworks(matching: query.isEmpty ? nil : query, page: 1)
            guard requestGeneration == generation else { return }
            artworks = page.artworks
            currentPage = page.currentPage
            hasMorePages = page.hasMorePages
            iiifBaseURL = page.iiifBaseURL ?? iiifBaseURL
            isShowingCachedContent = false
            phase = .content
            if query.isEmpty {
                cache?.save(DiscoverySnapshot(artworks: page.artworks, iiifBaseURL: page.iiifBaseURL))
            }
        } catch {
            guard requestGeneration == generation, !isCancellation(error) else { return }
            handleLoadFailure(error, query: query, preservingContent: preservingContentOnFailure)
        }
    }

    /// Routes a full-load failure to the right recovery: keep content, fall
    /// back to the offline snapshot, or fail the screen.
    ///
    /// - Parameters:
    ///   - error: The failure to surface.
    ///   - query: The query that failed.
    ///   - preservingContent: Whether existing content should survive.
    private func handleLoadFailure(_ error: Error, query: String, preservingContent: Bool) {
        if preservingContent, !artworks.isEmpty {
            refreshErrorMessage = friendlyMessage(for: error)
            phase = .content
        } else if query.isEmpty, let snapshot = cache?.load(), !snapshot.artworks.isEmpty {
            artworks = snapshot.artworks
            iiifBaseURL = snapshot.iiifBaseURL ?? iiifBaseURL
            currentPage = 1
            hasMorePages = false
            isShowingCachedContent = true
            phase = .content
        } else {
            phase = .failed(message: friendlyMessage(for: error))
        }
    }

    /// Whether an error represents task cancellation rather than a failure.
    ///
    /// `URLSession` reports cooperative cancellation as `URLError.cancelled`,
    /// not as `CancellationError`, so both must be recognized.
    ///
    /// - Parameter error: The error to classify.
    /// - Returns: `true` for cancellation errors.
    private func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }

    /// User-presentable message for a load failure.
    ///
    /// - Parameter error: The failure to describe.
    /// - Returns: A short, localized description.
    private func friendlyMessage(for error: Error) -> String {
        error.localizedDescription
    }
}


// MARK: - Detail Fetching

extension DiscoveryStore {

    /// Fetches the full record of a single artwork.
    ///
    /// Exposed here so detail screens reach the artwork source through the
    /// store that already owns it, keeping the app to a single composition
    /// root instead of a second injection path.
    ///
    /// - Parameter id: The museum identifier of the artwork.
    /// - Returns: The complete artwork record with its IIIF base URL.
    /// - Throws: ``ArtworkProviderError`` or a transport error such as `URLError`.
    func loadArtworkDetail(withID id: Int) async throws -> ArtworkDetail {
        try await provider.artwork(withID: id)
    }
}


// MARK: - Image URL Convenience

extension DiscoveryStore {

    /// Composes the image URL of an artwork using the store's IIIF base URL.
    ///
    /// - Parameters:
    ///   - artwork: The artwork whose image is needed.
    ///   - width: Requested image width.
    /// - Returns: The image URL, or `nil` when unavailable.
    func imageURL(for artwork: Artwork, width: IIIFImage.Width) -> URL? {
        artwork.imageURL(iiifBaseURL: iiifBaseURL, width: width)
    }
}
