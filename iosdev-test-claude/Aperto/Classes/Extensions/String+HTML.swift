//
//  String+HTML.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - String + HTML

nonisolated extension String {

    /// Common named HTML entities that appear in ARTIC descriptions.
    private static let namedHTMLEntities: [String: String] = [
        "amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'",
        "nbsp": " ", "ndash": "\u{2013}", "mdash": "\u{2014}",
        "lsquo": "\u{2018}", "rsquo": "\u{2019}",
        "ldquo": "\u{201C}", "rdquo": "\u{201D}",
        "hellip": "\u{2026}", "deg": "\u{00B0}", "times": "\u{00D7}",
        "eacute": "é", "egrave": "è", "agrave": "à", "ccedil": "ç",
        "auml": "ä", "ouml": "ö", "uuml": "ü",
    ]

    /// Plain-text rendering of an HTML fragment.
    ///
    /// Purpose-built for the small subset of markup the ARTIC API emits in
    /// `description` fields (paragraphs, emphasis, links, entities). A full
    /// HTML parser (`NSAttributedString`) would be main-thread-bound and
    /// disproportionate for this input.
    ///
    /// Closing block tags become paragraph breaks, remaining tags are dropped,
    /// entities are decoded, and whitespace is normalized.
    var htmlStripped: String {
        var text = replacing(#/(?i)<br\s*/?>|</p>|</div>|</li>|</h[1-6]>/#) { _ in "\n\n" }
        text = text.replacing(#/<[^>]+>/#, with: "")
        text = text.decodingHTMLEntities()
        text = text.replacing(#/[ \t]+\n/#) { _ in "\n" }
        text = text.replacing(#/\n{3,}/#) { _ in "\n\n" }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Decodes named, decimal, and hexadecimal HTML entities.
    ///
    /// Unknown entities are left untouched rather than dropped, so imperfect
    /// input stays readable.
    ///
    /// - Returns: The string with recognized entities replaced.
    private func decodingHTMLEntities() -> String {
        replacing(#/&(#x?[0-9a-fA-F]+|[a-zA-Z]+);/#) { match in
            let entity = String(match.output.1)
            if entity.hasPrefix("#") {
                let isHex = entity.lowercased().hasPrefix("#x")
                let digits = String(entity.dropFirst(isHex ? 2 : 1))
                guard
                    let code = UInt32(digits, radix: isHex ? 16 : 10),
                    let scalar = Unicode.Scalar(code)
                else { return String(match.output.0) }
                return String(Character(scalar))
            }
            return Self.namedHTMLEntities[entity] ?? String(match.output.0)
        }
    }
}
