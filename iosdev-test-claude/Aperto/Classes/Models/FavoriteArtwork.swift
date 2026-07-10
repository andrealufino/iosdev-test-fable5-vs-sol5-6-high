//
//  FavoriteArtwork.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - FavoriteArtwork

/// A saved artwork, stored as a full snapshot.
///
/// Persisting the whole ``Artwork`` record (plus the IIIF base URL captured at
/// save time) keeps favorites browsable even when the network is unavailable or
/// the artwork later disappears from API responses.
nonisolated struct FavoriteArtwork: nonisolated Codable, Identifiable, Hashable, Sendable {

    /// The artwork exactly as it was when the user saved it.
    var artwork: Artwork
    /// IIIF base URL captured at save time, used to rebuild image URLs offline.
    var iiifBaseURL: URL?
    /// Moment the user saved the artwork. Drives the newest-first ordering.
    var savedAt: Date

    /// Mirrors the artwork identifier so favorites can be deduplicated by it.
    var id: Int { artwork.id }
}
