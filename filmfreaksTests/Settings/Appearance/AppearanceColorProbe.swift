import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

/// Independent oracle. The production resolver never calls this conversion.
@MainActor
struct AppearanceColorProbe {
    let rgb: [Double]
    let opacity: Double

    init(_ color: Color, in environment: EnvironmentValues) {
        let value = color.resolve(in: environment)
        rgb = [Double(value.linearRed), Double(value.linearGreen), Double(value.linearBlue)]
        opacity = Double(value.opacity)
    }

    private static func encoded(_ value: Double) -> Double {
        value <= 0.0031308 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
    }

    private static func decoded(_ value: Double) -> Double {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }

    var bytes: [Int] {
        rgb.map { Int((Self.encoded($0) * 255).rounded()) }
    }

    func matches(_ expected: UInt32) -> Bool {
        bytes == [Int(expected >> 16), Int((expected >> 8) & 255), Int(expected & 255)]
            && opacity == 1
    }

    private static func luminance(_ values: [Double]) -> Double {
        0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]
    }

    /// Check the actual underlay. For alpha use the less favorable result of
    /// linear-light and encoded-sRGB source-over, without assuming white.
    func ratio(over background: Self) -> Double {
        let base = Self.luminance(background.rgb)
        func contrast(_ components: [Double]) -> Double {
            let foreground = Self.luminance(components)
            return (max(base, foreground) + 0.05) / (min(base, foreground) + 0.05)
        }
        if opacity == 1 { return contrast(rgb) }
        let linear = zip(rgb, background.rgb).map { pair in
            pair.0 * opacity + pair.1 * (1 - opacity)
        }
        let encoded = zip(rgb, background.rgb).map { pair in
            let ink = Self.encoded(pair.0)
            let baseChannel = Self.encoded(pair.1)
            return Self.decoded(ink * opacity + baseChannel * (1 - opacity))
        }
        return min(contrast(linear), contrast(encoded))
    }
}

@MainActor
struct AppearanceTestContext {
    let environment: EnvironmentValues
    let access: MovieDetailAccessibilitySettings

    init(_ scheme: ColorScheme, high: Bool = false, opaque: Bool = false) {
        var values = EnvironmentValues()
        values.colorScheme = scheme
        environment = values
        access = MovieDetailAccessibilitySettings(reduceMotion: false,
                                                 reduceTransparency: opaque, increasedContrast: high)
    }

    func resolve(_ style: AppearanceSurfaceStyle, _ settings: DisplaySettings,
                 accent: AppearanceAccentSource = .design) -> AppearancePalette {
        settings.appearancePalette(for: style, in: environment, accessibility: access, accent: accent)
    }

    func sample(_ color: Color) -> AppearanceColorProbe {
        AppearanceColorProbe(color, in: environment)
    }
}
