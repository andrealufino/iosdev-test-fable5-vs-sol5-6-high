//
//  DiscoverView.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// The composed discovery, search, refresh, and pagination experience.
struct DiscoverView: View {
    @Environment(GalleryStore.self) private var galleryStore
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var columns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            [GridItem(.flexible(), spacing: 20)]
        } else {
            [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)]
        }
    }

    var body: some View {
        @Bindable var galleryStore = galleryStore

        Group {
            switch galleryStore.phase {
            case .idle, .loading:
                initialLoadingView
            case .failed(let message):
                failureView(message: message)
            case .empty:
                emptyView
            case .loaded:
                discoveryContent
            }
        }
        .navigationTitle("Patera")
        .navigationBarTitleDisplayMode(.large)
        .searchable(
            text: Binding(
                get: { galleryStore.searchQuery },
                set: { galleryStore.search(for: $0) }
            ),
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search artists, titles, places"
        )
        .task {
            await galleryStore.loadInitialContent()
        }
        .overlay(alignment: .bottom) {
            if let message = galleryStore.transientMessage {
                MessageBanner(message: message) {
                    galleryStore.clearTransientMessage()
                }
                .padding()
            }
        }
    }

    private var initialLoadingView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.secondary.opacity(0.1))
                    .frame(height: 480)
                    .overlay { ProgressView("Opening the collection") }
                Text("Public-domain art, one encounter at a time.")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .accessibilityLabel("Loading public-domain artworks")
    }

    private var discoveryContent: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 28) {
                if let featuredArtwork = galleryStore.artworks.first {
                    FeaturedArtworkCard(artwork: featuredArtwork)
                }

                if galleryStore.artworks.count > 1 {
                    VStack(alignment: .leading, spacing: 16) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(galleryStore.searchQuery.nonEmpty == nil ? "Explore the collection" : "Search results")
                                .font(.title2.bold())
                            Spacer()
                            if galleryStore.isSearching {
                                ProgressView()
                                    .controlSize(.small)
                                    .accessibilityLabel("Updating search results")
                            }
                        }

                        LazyVGrid(columns: columns, alignment: .leading, spacing: 28) {
                            ForEach(galleryStore.artworks.dropFirst()) { artwork in
                                ArtworkCollectionCard(artwork: artwork)
                            }
                        }
                    }
                }

                if galleryStore.isLoadingNextPage {
                    ProgressView("Loading more")
                        .frame(maxWidth: .infinity)
                        .padding()
                } else {
                    Color.clear
                        .frame(height: 1)
                        .task(id: galleryStore.artworks.count) {
                            await galleryStore.loadNextPage()
                        }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 32)
        }
        .refreshable {
            await galleryStore.refresh()
        }
    }

    private var emptyView: some View {
        ContentUnavailableView {
            Label(
                galleryStore.searchQuery.nonEmpty == nil ? "No artworks available" : "No matches",
                systemImage: "rectangle.stack.badge.questionmark"
            )
        } description: {
            Text(
                galleryStore.searchQuery.nonEmpty == nil
                    ? "The public-domain collection has no displayable records right now."
                    : "Try a broader artist, title, or place."
            )
        } actions: {
            Button("Try again") {
                Task { await galleryStore.refresh() }
            }
            .buttonStyle(.borderedProminent)
        }
    }

    /// Creates a recoverable initial-error state.
    ///
    /// - Parameter message: The localized network failure.
    /// - Returns: A content-unavailable retry view.
    private func failureView(message: String) -> some View {
        ContentUnavailableView {
            Label("Collection unavailable", systemImage: "wifi.exclamationmark")
        } description: {
            Text(message)
        } actions: {
            Button("Try again") {
                Task { await galleryStore.refresh() }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
