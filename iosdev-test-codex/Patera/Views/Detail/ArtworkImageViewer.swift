//
//  ArtworkImageViewer.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

/// A focused, zoomable full-screen artwork image presentation.
struct ArtworkImageViewer: View {
    let artwork: Artwork

    @Environment(\.dismiss) private var dismiss
    @State private var magnification = 1.0

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                ScrollView([.horizontal, .vertical]) {
                    ArtworkImageView(artwork: artwork, contentMode: .fit)
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .scaleEffect(magnification)
                        .gesture(
                            MagnifyGesture()
                                .onChanged { value in
                                    magnification = min(max(value.magnification, 1), 4)
                                }
                        )
                }
                .background(Color.black)
            }
            .ignoresSafeArea()
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                    .labelStyle(.iconOnly)
                    .frame(width: 44, height: 44)
                }
            }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }
}

