//
//  ArtworkZoomView.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - ArtworkZoomView

/// Full-screen, zoomable presentation of an artwork image.
///
/// Supports pinch-to-zoom (1x–4x), drag panning while zoomed, and double-tap
/// to toggle zoom. Animations are disabled when Reduce Motion is on.
struct ArtworkZoomView: View {

    /// Zoom level applied by a double tap.
    private static let doubleTapZoom = 2.5
    /// Maximum pinch zoom.
    private static let maximumZoom = 4.0


    // MARK: State & Environment

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var zoomScale = 1.0
    @State private var panOffset = CGSize.zero
    @GestureState private var pinchScale = 1.0
    @GestureState private var dragTranslation = CGSize.zero

    /// URL of the image to present.
    let imageURL: URL?
    /// The artwork, used for placeholders and accessibility.
    let artwork: Artwork


    // MARK: Body

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black
                .ignoresSafeArea()
            ArtworkImageView(url: imageURL, artwork: artwork)
                .aspectRatio(artwork.imageAspectRatio, contentMode: .fit)
                .scaleEffect(zoomScale * pinchScale)
                .offset(
                    x: panOffset.width + dragTranslation.width,
                    y: panOffset.height + dragTranslation.height
                )
                .gesture(zoomGesture)
                .gesture(panGesture)
                .onTapGesture(count: 2) {
                    toggleZoom()
                }
                .accessibilityLabel(artwork.thumbnail?.altText ?? "Image of \(artwork.title)")
                .accessibilityZoomAction { action in
                    switch action.direction {
                    case .zoomIn:
                        setZoom(min(zoomScale * 2, Self.maximumZoom))
                    case .zoomOut:
                        setZoom(max(zoomScale / 2, 1))
                    }
                }
            closeButton
        }
        .preferredColorScheme(.dark)
    }


    // MARK: Computed Properties

    /// Dismiss control pinned to the top trailing corner.
    private var closeButton: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.title)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.white)
                .padding(16)
        }
        .accessibilityLabel("Close")
    }

    /// Pinch gesture updating the live scale and committing it on end.
    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .updating($pinchScale) { value, state, _ in
                state = value.magnification
            }
            .onEnded { value in
                setZoom(min(max(zoomScale * value.magnification, 1), Self.maximumZoom))
            }
    }

    /// Drag gesture for panning, active only while zoomed in.
    private var panGesture: some Gesture {
        DragGesture()
            .updating($dragTranslation) { value, state, _ in
                guard zoomScale > 1 else { return }
                state = value.translation
            }
            .onEnded { value in
                guard zoomScale > 1 else { return }
                panOffset.width += value.translation.width
                panOffset.height += value.translation.height
            }
    }


    // MARK: Private Methods

    /// Switches between fit and the double-tap zoom level.
    private func toggleZoom() {
        setZoom(zoomScale > 1 ? 1 : Self.doubleTapZoom)
    }

    /// Applies a zoom level, resetting the pan when returning to fit.
    ///
    /// - Parameter scale: The new zoom scale.
    private func setZoom(_ scale: Double) {
        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8)) {
            zoomScale = scale
            if scale <= 1 {
                panOffset = .zero
            }
        }
    }
}


// MARK: - Preview

#Preview {
    ArtworkZoomView(imageURL: nil, artwork: .previewBedroom)
}
