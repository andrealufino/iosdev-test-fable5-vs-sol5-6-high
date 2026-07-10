//
//  ArtworkImageView.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI
import UIKit

/// An accessible remote artwork image with intentional loading and missing-image states.
struct ArtworkImageView: View {
    let artwork: Artwork
    let contentMode: ContentMode

    @Environment(\.accessibilityReduceMotion) private var isReduceMotionEnabled

    var body: some View {
        Group {
            if let imageURL = artwork.imageURL {
                AsyncImage(
                    url: imageURL,
                    transaction: Transaction(animation: isReduceMotionEnabled ? nil : .easeOut(duration: 0.25))
                ) { phase in
                    switch phase {
                    case .empty:
                        loadingPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: contentMode)
                            .transition(.opacity)
                    case .failure:
                        fallbackPlaceholder
                    @unknown default:
                        fallbackPlaceholder
                    }
                }
            } else {
                fallbackPlaceholder
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(artwork.imageAccessibilityLabel)
        .accessibilityAddTraits(.isImage)
    }

    private var loadingPlaceholder: some View {
        ZStack {
            Color.secondary.opacity(0.08)
            lowQualityImage
            ProgressView()
                .controlSize(.small)
        }
        .accessibilityLabel("Loading artwork image")
    }

    @ViewBuilder
    private var fallbackPlaceholder: some View {
        if lowQualityUIImage != nil {
            lowQualityImage
        } else {
            missingImagePlaceholder
        }
    }

    @ViewBuilder
    private var lowQualityImage: some View {
        if let image = lowQualityUIImage {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
                .blur(radius: 5)
                .scaleEffect(1.04)
                .clipped()
        }
    }

    private var lowQualityUIImage: UIImage? {
        guard let encodedImage = artwork.thumbnailLQIP,
              let separatorIndex = encodedImage.firstIndex(of: ","),
              let data = Data(
                base64Encoded: String(encodedImage[encodedImage.index(after: separatorIndex)...])
              ) else {
            return nil
        }
        return UIImage(data: data)
    }

    private var missingImagePlaceholder: some View {
        ZStack {
            Color.secondary.opacity(0.1)
            VStack(spacing: 8) {
                Image(systemName: "photo.badge.exclamationmark")
                    .font(.title2)
                Text("Image unavailable")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
        }
    }
}
