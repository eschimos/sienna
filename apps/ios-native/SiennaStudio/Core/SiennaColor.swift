import SwiftUI

/// An sRGB colour and the ways to write it down
struct SiennaColor: Hashable, Sendable {
    /// "#D77757"
    let hex: String
    let red: Double
    let green: Double
    let blue: Double

    init?(hex: String) {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : hex[...]
        guard digits.count == 6, let value = UInt32(digits, radix: 16) else { return nil }
        self.hex = "#" + digits.uppercased()
        red = Double(value >> 16) / 255
        green = Double(value >> 8 & 0xFF) / 255
        blue = Double(value & 0xFF) / 255
    }

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue) }

    private static func linear(_ channel: Double) -> Double {
        channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
    }

    /// WCAG 2 relative luminance
    var luminance: Double {
        0.2126 * Self.linear(red) + 0.7152 * Self.linear(green) + 0.0722 * Self.linear(blue)
    }

    func contrast(with other: SiennaColor) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// Lightness 0 to 1, chroma, and hue in degrees (Björn Ottosson's OKLab)
    var oklch: (lightness: Double, chroma: Double, hue: Double) {
        let (r, g, b) = (Self.linear(red), Self.linear(green), Self.linear(blue))
        let l = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
        let lightness = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
        let a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        let bAxis = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        let hue = atan2(bAxis, a) * 180 / .pi
        return (lightness, hypot(a, bAxis), hue < 0 ? hue + 360 : hue)
    }

    /// "oklch(67.1% 0.131 38.9)", ready for CSS. A grey has no hue, so it says 0.
    var oklchText: String {
        let (lightness, chroma, hue) = oklch
        let isGrey = chroma < 0.0005
        return String(format: "oklch(%.1f%% %.3f %.1f)", lightness * 100, isGrey ? 0 : chroma, isGrey ? 0 : hue)
    }
}

extension SiennaColor: Decodable {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let color = SiennaColor(hex: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "\(text) is not a colour")
        }
        self = color
    }
}
