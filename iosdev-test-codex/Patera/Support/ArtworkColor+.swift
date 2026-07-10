//
//  ArtworkColor+.swift
//  Patera
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI

extension ArtworkColor {
    /// A bounded SwiftUI color derived from the API's HSL-like metadata.
    var swiftUIColor: Color {
        Color(
            hue: hue / 360,
            saturation: min(max(saturation / 100, 0.18), 0.72),
            brightness: min(max(lightness / 100 + 0.18, 0.34), 0.82)
        )
    }
}

