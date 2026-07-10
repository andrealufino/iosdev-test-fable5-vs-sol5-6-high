//
//  String+.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation

extension String {
    /// The trimmed value when it contains visible content.
    var nonEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// A safe plain-text rendering of basic HTML-formatted API metadata.
    var plainTextFromHTML: String {
        let blockSeparated = replacingOccurrences(
            of: "</?(p|br|div|li|h[1-6])[^>]*>",
            with: "\n",
            options: [.regularExpression, .caseInsensitive]
        )
        let withoutTags = blockSeparated.replacingOccurrences(
            of: "<[^>]+>",
            with: "",
            options: .regularExpression
        )
        return withoutTags
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

