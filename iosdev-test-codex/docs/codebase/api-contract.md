# API Contract Notes

Version: 1.0.0  
Last edited: 2026-07-10

Patera uses the Art Institute of Chicago API search and detail endpoints. `ArtworkRequestFactory.fields` is the single source of truth for requested metadata. Search applies `query[term][is_public_domain]=true`; normalization repeats the rights check locally. Image URLs use the response-specific `config.iiif_url` plus `image_id/full/843,/0/default.jpg`.

Descriptions are treated as untrusted presentation data: block boundaries are retained, markup is removed, common entities are decoded, and raw HTML never reaches SwiftUI views.

