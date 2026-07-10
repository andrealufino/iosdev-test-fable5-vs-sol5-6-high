//
//  DiscoveryCache.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - DiscoverySnapshot

/// The minimal state needed to restore the Discover screen offline: the first
/// browse page and the IIIF base URL to rebuild image URLs.
nonisolated struct DiscoverySnapshot: nonisolated Codable {

    /// Artworks of the first browse page.
    var artworks: [Artwork]
    /// IIIF base URL captured with the page.
    var iiifBaseURL: URL?
}


// MARK: - DiscoveryCache

/// Best-effort disk cache backing offline launches of the Discover screen.
///
/// Deliberately lightweight: a single JSON file in the system Caches directory,
/// holding only the last successful first browse page. Read and write failures
/// are non-fatal by design — the cache is an enhancement, never a requirement.
struct DiscoveryCache {

    /// Location of the snapshot file.
    let fileURL: URL


    // MARK: Initialization

    /// Creates a cache at the default location in the Caches directory.
    static func standard() -> DiscoveryCache {
        let directory = URL.cachesDirectory
        return DiscoveryCache(fileURL: directory.appending(path: "discovery-snapshot.json"))
    }


    // MARK: Public Methods

    /// Loads the last saved snapshot.
    ///
    /// - Returns: The snapshot, or `nil` when none exists or it cannot be read.
    func load() -> DiscoverySnapshot? {
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? JSONDecoder().decode(DiscoverySnapshot.self, from: data)
    }

    /// Saves a snapshot, replacing the previous one.
    ///
    /// Failures are intentionally ignored: losing a cache write only costs the
    /// next offline launch its fallback content.
    ///
    /// - Parameter snapshot: The snapshot to persist.
    func save(_ snapshot: DiscoverySnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
