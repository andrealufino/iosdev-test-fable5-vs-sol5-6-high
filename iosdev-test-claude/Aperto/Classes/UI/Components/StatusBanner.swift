//
//  StatusBanner.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - StatusBanner

/// Inline, non-blocking notice shown above content: offline mode, failed
/// refresh, and similar recoverable conditions.
struct StatusBanner: View {

    /// Short message describing the condition.
    let message: String
    /// SF Symbol name illustrating the condition.
    let systemImage: String
    /// Optional retry handler; when present, a Retry button is shown.
    var retryAction: (() -> Void)?


    // MARK: Body

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: systemImage)
                .foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let retryAction {
                Button("Retry", action: retryAction)
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }
}


// MARK: - Preview

#Preview(traits: .sizeThatFitsLayout) {
    VStack(spacing: 12) {
        StatusBanner(
            message: "You're offline. Showing artworks from your last visit.",
            systemImage: "wifi.slash"
        )
        StatusBanner(
            message: "Couldn't refresh the collection.",
            systemImage: "exclamationmark.triangle",
            retryAction: {}
        )
    }
    .padding()
}
