//
//  Color+Aperto.swift
//  Aperto
//
//  Created by Andrea Mario Lufino on 10/07/26.
//  Copyright © 2026 Andrea Mario Lufino. All rights reserved.
//

import SwiftUI


// MARK: - Color + HSL

extension Color {

    /// Creates a color from HSL components, the color space used by the ARTIC
    /// `color` field. SwiftUI natively speaks HSB, so lightness is converted.
    ///
    /// - Parameters:
    ///   - hue: Hue in degrees, 0...360.
    ///   - saturation: Saturation fraction, 0...1.
    ///   - lightness: Lightness fraction, 0...1.
    init(hslHue hue: Double, saturation: Double, lightness: Double) {
        let brightness = lightness + saturation * min(lightness, 1 - lightness)
        let hsbSaturation = brightness == 0 ? 0 : 2 * (1 - lightness / brightness)
        self.init(hue: hue / 360, saturation: hsbSaturation, brightness: brightness)
    }
}


// MARK: - DominantColor + Color

extension DominantColor {

    /// SwiftUI color for this dominant color.
    ///
    /// Used exclusively for decorative surfaces (image placeholders, ambient
    /// glows) and never for text, so it cannot harm readability.
    var displayColor: Color {
        Color(hslHue: hue, saturation: saturation / 100, lightness: lightness / 100)
    }
}
