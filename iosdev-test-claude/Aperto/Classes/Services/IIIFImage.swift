//
//  IIIFImage.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - IIIFImage

/// Builds IIIF Image API URLs from the base URL reported by the ARTIC API.
///
/// URLs follow the museum's recommended pattern:
/// `{iiif_url}/{image_id}/full/{width},/0/default.jpg`.
nonisolated enum IIIFImage {

    /// Image widths used by the app, matching the museum's guidance.
    enum Width: Int {
        /// Grid cells and small previews.
        case thumbnail = 400
        /// Detail and full-screen presentation; 843 is the size the museum
        /// recommends and caches aggressively on its CDN.
        case standard = 843
    }

    /// Composes the URL of an artwork image.
    ///
    /// - Parameters:
    ///   - baseURL: IIIF service base URL from the API `config` block.
    ///   - imageID: The artwork's IIIF image identifier.
    ///   - width: Requested image width.
    /// - Returns: The image URL, or `nil` when the identifier is empty or the
    ///   composed string is not a valid URL.
    static func url(baseURL: URL, imageID: String, width: Width) -> URL? {
        guard !imageID.isEmpty else { return nil }
        var base = baseURL.absoluteString
        while base.hasSuffix("/") {
            base.removeLast()
        }
        return URL(string: "\(base)/\(imageID)/full/\(width.rawValue),/0/default.jpg")
    }
}


// MARK: - Artwork Convenience

extension Artwork {

    /// Composes the URL of this artwork's image.
    ///
    /// - Parameters:
    ///   - iiifBaseURL: IIIF service base URL from the API `config` block.
    ///   - width: Requested image width.
    /// - Returns: The image URL, or `nil` when the artwork has no image or the
    ///   base URL is unknown.
    nonisolated func imageURL(iiifBaseURL: URL?, width: IIIFImage.Width) -> URL? {
        guard let iiifBaseURL, let imageID else { return nil }
        return IIIFImage.url(baseURL: iiifBaseURL, imageID: imageID, width: width)
    }
}
