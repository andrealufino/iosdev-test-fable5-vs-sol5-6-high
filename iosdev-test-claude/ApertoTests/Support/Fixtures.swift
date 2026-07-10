//
//  Fixtures.swift
//  ApertoTests
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import Foundation


// MARK: - Fixtures

/// Canned API payloads mirroring real ARTIC responses.
enum Fixtures {

    /// A search page with one public-domain record, one copyrighted record,
    /// and one malformed record (string `id`), plus pagination and config.
    static let searchResponse = Data("""
    {
      "pagination": {
        "total": 61659,
        "limit": 20,
        "offset": 0,
        "total_pages": 3083,
        "current_page": 1
      },
      "data": [
        {
          "_score": 3530371.5,
          "id": 28560,
          "title": "The Bedroom",
          "artist_display": "Vincent van Gogh (Dutch, 1853\\u20131890)",
          "date_display": "1889",
          "image_id": "6644829f-f292-c5c4-a73c-0356a6fdbf0d",
          "thumbnail": {
            "lqip": "data:image/gif;base64,R0lGODlhBgAFAPQAAA==",
            "width": 12614,
            "height": 9875,
            "alt_text": "Painting of bedroom, blue walls, green window."
          },
          "is_public_domain": true,
          "color": { "h": 40, "l": 34, "s": 65, "percentage": 0.001, "population": 1591 }
        },
        {
          "_score": 1000.0,
          "id": 999,
          "title": "Copyrighted Work",
          "artist_display": "Someone Living",
          "date_display": "1998",
          "image_id": null,
          "thumbnail": null,
          "is_public_domain": false,
          "color": null
        },
        {
          "id": "not-a-number",
          "title": "Broken Record"
        }
      ],
      "info": { "license_text": "CC0" },
      "config": {
        "iiif_url": "https://www.artic.edu/iiif/2",
        "website_url": "http://www.artic.edu"
      }
    }
    """.utf8)

    /// The final page of a result set (`current_page == total_pages`).
    static let lastPageResponse = Data("""
    {
      "pagination": { "total": 21, "limit": 20, "offset": 20, "total_pages": 2, "current_page": 2 },
      "data": [
        { "id": 77, "title": "Closing Piece", "is_public_domain": true }
      ],
      "config": { "iiif_url": "https://www.artic.edu/iiif/2" }
    }
    """.utf8)

    /// A complete detail response with HTML description and full metadata.
    static let detailResponse = Data("""
    {
      "data": {
        "id": 129884,
        "title": "Starry Night and the Astronauts",
        "artist_display": "Alma Thomas\\nAmerican, 1891\\u20131978",
        "date_display": "1972",
        "place_of_origin": "United States",
        "description": "<p>After decades as a <em>representational</em> painter &amp; teacher.</p>",
        "short_description": "Alma Thomas was enthralled by outer space.",
        "dimensions": "152.4 \\u00d7 134.6 cm (60 \\u00d7 53 in.)",
        "medium_display": "Acrylic on canvas",
        "is_public_domain": true,
        "copyright_notice": null,
        "image_id": "e966799b-97ee-1cc6-bd2f-a94b4b8bb8f9",
        "thumbnail": { "lqip": null, "width": 5376, "height": 6112, "alt_text": "Abstract painting." },
        "color": { "h": 210, "l": 43, "s": 51 }
      },
      "info": { "license_text": "CC0" },
      "config": { "iiif_url": "https://www.artic.edu/iiif/2" }
    }
    """.utf8)

    /// A record containing only the required identifier.
    static let minimalArtwork = Data("""
    { "id": 5 }
    """.utf8)

    /// A record whose optional fields all carry the wrong type.
    static let typeMismatchedArtwork = Data("""
    {
      "id": 6,
      "title": 42,
      "artist_display": ["array"],
      "image_id": 12.5,
      "thumbnail": "not-an-object",
      "is_public_domain": "yes",
      "color": []
    }
    """.utf8)
}
