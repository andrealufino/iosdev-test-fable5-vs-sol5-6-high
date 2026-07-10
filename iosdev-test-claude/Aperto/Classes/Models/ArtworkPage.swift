//
//  ArtworkPage.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - ArtworkPage

/// One page of public-domain artworks, ready for presentation.
///
/// This is the provider-agnostic result of a browse or search request: records
/// are already filtered to public domain, and the IIIF base URL needed to build
/// image URLs travels with the page.
nonisolated struct ArtworkPage: Sendable {

    /// The public-domain artworks in this page.
    var artworks: [Artwork]
    /// 1-based index of this page.
    var currentPage: Int
    /// Whether another page can be requested after this one.
    var hasMorePages: Bool
    /// Base URL of the IIIF image service reported by the API.
    var iiifBaseURL: URL?
}


// MARK: - ArtworkDetail

/// Full record of a single artwork plus the IIIF base URL from the same response.
nonisolated struct ArtworkDetail: Sendable {

    /// The complete artwork record.
    var artwork: Artwork
    /// Base URL of the IIIF image service reported by the API.
    var iiifBaseURL: URL?
}
