//
//  ArtworkImageView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI
import UIKit


// MARK: - ArtworkImageView

/// Loads and displays an artwork image with layered placeholders.
///
/// While loading, it shows the artwork's dominant color topped by the museum's
/// LQIP micro-preview, so cells carry the artwork's palette before pixels
/// arrive. Decoded images are cached in memory (`ImageMemoryCache`) on top of
/// the `URLCache` disk layer, so scrolling back never re-decodes.
///
/// The view fills whatever frame the parent gives it; callers own the aspect
/// ratio and clipping.
struct ArtworkImageView: View {

    /// Loading state of the remote image.
    private enum LoadPhase: Equatable {
        case loading
        case success(UIImage)
        case failure
    }


    // MARK: State & Environment

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadPhase: LoadPhase = .loading

    /// URL of the image, or `nil` when the artwork has no image at all.
    let url: URL?
    /// The artwork, used for its dominant color and LQIP placeholder.
    let artwork: Artwork


    // MARK: Body

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                placeholderColor
                if let lqip = lqipImage {
                    Image(uiImage: lqip)
                        .resizable()
                        .scaledToFill()
                }
                switch loadPhase {
                case .loading:
                    Color.clear
                case .success(let image):
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(reduceMotion ? .identity : .opacity)
                case .failure:
                    Image(systemName: "photo")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .task(id: url) {
            await loadImage()
        }
    }


    // MARK: Computed Properties

    /// Decorative backdrop derived from the artwork's dominant color, dimmed
    /// enough to sit behind any content in both appearances.
    private var placeholderColor: some View {
        (artwork.color?.displayColor ?? Color(.secondarySystemBackground))
            .opacity(0.35)
            .background(Color(.secondarySystemBackground))
    }

    /// The museum's inline low-quality preview, when present and decodable.
    private var lqipImage: UIImage? {
        guard
            let lqip = artwork.thumbnail?.lqip,
            let commaIndex = lqip.firstIndex(of: ","),
            let data = Data(base64Encoded: String(lqip[lqip.index(after: commaIndex)...]))
        else { return nil }
        return UIImage(data: data)
    }


    // MARK: Private Methods

    /// Loads the image from cache or network and publishes the result.
    ///
    /// Cancellation (scrolling away) leaves the placeholder in place; any other
    /// failure switches to the explicit failure state.
    private func loadImage() async {
        guard let url else {
            loadPhase = .failure
            return
        }
        if let cached = ImageMemoryCache.image(for: url) {
            loadPhase = .success(cached)
            return
        }
        // The museum's image CDN sits behind bot protection that rejects
        // requests without a same-origin Referer. The origin is derived from
        // the image URL itself, which in turn comes from the API config.
        var request = URLRequest(url: url)
        if let scheme = url.scheme, let host = url.host() {
            request.setValue("\(scheme)://\(host)/", forHTTPHeaderField: "Referer")
        }
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard
                let httpResponse = response as? HTTPURLResponse,
                (200..<300).contains(httpResponse.statusCode),
                let image = UIImage(data: data)
            else {
                loadPhase = .failure
                return
            }
            ImageMemoryCache.store(image, for: url)
            withAnimation(reduceMotion ? nil : .easeIn(duration: 0.2)) {
                loadPhase = .success(image)
            }
        } catch {
            let isCancellation = error is CancellationError
                || (error as? URLError)?.code == .cancelled
            guard !isCancellation else { return }
            loadPhase = .failure
        }
    }
}


// MARK: - ImageMemoryCache

/// In-memory cache of decoded images, bounded by estimated pixel cost.
///
/// Complements the disk-level `URLCache`: disk avoids re-downloading, this
/// avoids re-decoding JPEGs while the user scrolls.
enum ImageMemoryCache {

    private static let cache: NSCache<NSURL, UIImage> = {
        let cache = NSCache<NSURL, UIImage>()
        cache.totalCostLimit = 128 * 1024 * 1024
        return cache
    }()

    /// Returns the cached image for a URL, if any.
    ///
    /// - Parameter url: The image URL used as cache key.
    /// - Returns: The decoded image, or `nil` on a miss.
    static func image(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    /// Stores a decoded image, costed by its approximate byte size.
    ///
    /// - Parameters:
    ///   - image: The decoded image.
    ///   - url: The image URL used as cache key.
    static func store(_ image: UIImage, for url: URL) {
        let pixelCost = Int(image.size.width * image.size.height * image.scale * image.scale * 4)
        cache.setObject(image, forKey: url as NSURL, cost: pixelCost)
    }
}


// MARK: - Preview

#Preview(traits: .sizeThatFitsLayout) {
    ArtworkImageView(url: nil, artwork: .previewBedroom)
        .aspectRatio(0.8, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .padding()
}
