//
//  DiscoverView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - DiscoverView

/// The main screen: daily highlight, browsable collection, and search.
///
/// All content state lives in ``DiscoveryStore``; this view renders its phases
/// and forwards user intent (search text, refresh, retry, pagination).
struct DiscoverView: View {

    // MARK: State & Environment

    @Environment(DiscoveryStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var searchText = ""
    @Namespace private var zoomNamespace


    // MARK: Body

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Aperto")
                .navigationDestination(for: ArtworkRoute.self) { route in
                    ArtworkDetailView(route: route)
                        .navigationTransition(.zoom(sourceID: route.transitionID, in: zoomNamespace))
                }
        }
        .searchable(text: $searchText, prompt: "Artists, titles, places")
        .task {
            await store.loadInitialContent()
        }
        .task(id: searchText) {
            // Debounce typing; SwiftUI cancels the previous task on each change.
            try? await Task.sleep(for: .milliseconds(300))
            guard !Task.isCancelled else { return }
            await store.search(for: searchText)
        }
    }


    // MARK: Computed Properties

    /// Grid layout: two columns, collapsing to one at accessibility text sizes.
    private var gridColumns: [GridItem] {
        let count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        return Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: count)
    }

    /// Screen content for the store's current phase.
    @ViewBuilder private var content: some View {
        switch store.phase {
        case .loading:
            loadingPlaceholder
        case .failed(let message):
            failureView(message: message)
        case .content:
            collectionView
        }
    }

    /// Scrollable collection: banners, highlight, grid, pagination footer.
    private var collectionView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                banner
                if let featured = store.featuredArtwork {
                    sectionHeader("Today's Highlight")
                    NavigationLink(value: featuredRoute(for: featured)) {
                        FeaturedArtworkCard(
                            artwork: featured,
                            imageURL: store.imageURL(for: featured, width: .standard)
                        )
                    }
                    .buttonStyle(.plain)
                    .matchedTransitionSource(id: "featured-\(featured.id)", in: zoomNamespace)
                }
                if !store.collection.isEmpty {
                    sectionHeader(store.activeQuery.isEmpty ? "The Collection" : "Results")
                    artworkGrid
                    paginationFooter
                } else if store.featuredArtwork == nil {
                    emptyResults
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .refreshable {
            await store.refresh()
        }
    }

    /// The two-column artwork grid.
    private var artworkGrid: some View {
        LazyVGrid(columns: gridColumns, alignment: .leading, spacing: 24) {
            ForEach(store.collection) { artwork in
                NavigationLink(value: gridRoute(for: artwork)) {
                    ArtworkCard(
                        artwork: artwork,
                        imageURL: store.imageURL(for: artwork, width: .thumbnail)
                    )
                }
                .buttonStyle(.plain)
                .matchedTransitionSource(id: "grid-\(artwork.id)", in: zoomNamespace)
            }
        }
    }

    /// Footer that triggers the next page as it becomes visible.
    @ViewBuilder private var paginationFooter: some View {
        if store.hasMorePages {
            HStack {
                Spacer()
                ProgressView()
                    .accessibilityLabel("Loading more artworks")
                Spacer()
            }
            .padding(.vertical, 12)
            .task(id: store.collection.count) {
                await store.loadMoreContent()
            }
        }
    }

    /// Offline or refresh-failure notice. Hidden when everything is fine.
    @ViewBuilder private var banner: some View {
        if store.isShowingCachedContent {
            StatusBanner(
                message: "You're offline. Showing artworks from your last visit.",
                systemImage: "wifi.slash"
            )
        } else if let message = store.refreshErrorMessage {
            StatusBanner(
                message: message,
                systemImage: "exclamationmark.triangle",
                retryAction: {
                    Task { await store.refresh() }
                }
            )
        }
    }

    /// Empty state for both an empty collection and a search with no matches.
    @ViewBuilder private var emptyResults: some View {
        if store.activeQuery.isEmpty {
            ContentUnavailableView(
                "No Artworks",
                systemImage: "photo.on.rectangle.angled",
                description: Text("The collection is empty right now. Pull to refresh.")
            )
            .padding(.top, 40)
        } else {
            ContentUnavailableView.search(text: store.activeQuery)
                .padding(.top, 40)
        }
    }

    /// Redacted skeleton shown during the first load and new searches.
    private var loadingPlaceholder: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                RoundedRectangle(cornerRadius: 24)
                    .fill(.quaternary.opacity(0.5))
                    .aspectRatio(0.85, contentMode: .fit)
                LazyVGrid(columns: gridColumns, spacing: 24) {
                    ForEach(0..<4, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.quaternary.opacity(0.5))
                            .aspectRatio(0.8, contentMode: .fit)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollDisabled(true)
        .accessibilityElement()
        .accessibilityLabel("Loading artworks")
    }


    // MARK: Private Methods

    /// Full-screen failure state with a retry action.
    ///
    /// - Parameter message: Description of what went wrong.
    private func failureView(message: String) -> some View {
        ContentUnavailableView {
            Label("Can't Reach the Museum", systemImage: "wifi.exclamationmark")
        } description: {
            Text(message)
        } actions: {
            Button("Try Again") {
                Task { await store.retry() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    /// Small-caps section header used across the screen.
    ///
    /// - Parameter title: The header text.
    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.footnote.smallCaps().weight(.semibold))
            .tracking(1.4)
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }

    /// Navigation route for the featured hero.
    ///
    /// - Parameter artwork: The highlighted artwork.
    private func featuredRoute(for artwork: Artwork) -> ArtworkRoute {
        ArtworkRoute(
            artwork: artwork,
            iiifBaseURL: store.iiifBaseURL,
            transitionID: "featured-\(artwork.id)"
        )
    }

    /// Navigation route for a grid cell.
    ///
    /// - Parameter artwork: The tapped artwork.
    private func gridRoute(for artwork: Artwork) -> ArtworkRoute {
        ArtworkRoute(
            artwork: artwork,
            iiifBaseURL: store.iiifBaseURL,
            transitionID: "grid-\(artwork.id)"
        )
    }
}


// MARK: - Preview

#Preview {
    NavigationStack {
        DiscoverView()
    }
    .environment(DiscoveryStore.preview)
    .environment(FavoritesStore.preview)
}
