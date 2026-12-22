internal import SwiftUI

/// A manual accent is both an ink on the surfaces and the fill behind onAccent.
/// In linear sRGB only the lightest dark or darkest light surface limits that pair.
enum AppearanceAccentContrast {
    /// Pick the higher-contrast checkmark for an opaque, resolved color.
    static func checkmark(on fill: Color, in environment: EnvironmentValues) -> Color {
        let level = Sample(fill.resolve(in: environment)).luminance + 0.05
        return level / 0.05 > 1.05 / level ? .black : .white
    }

    static func adjusted(
        _ preference: Color, in environment: EnvironmentValues,
        dark: Bool, increasedContrast: Bool, against backgrounds: [Color]
    ) -> Color {
        let target = increasedContrast ? 7.0 : 4.65
        let luminances = backgrounds.map { Sample($0.resolve(in: environment)).luminance }
        let base = dark ? (luminances.max() ?? 0) : (luminances.min() ?? 1)
        let limit = dark ? (base + 0.05) * target - 0.05 : (base + 0.05) / target - 0.05
        let source = Sample(preference.resolve(in: environment))
        let brightness = source.luminance

        // Normalize to an opaque, in-gamut fill. Keep the hue if it already passes.
        let endpoint = dark ? 1.0 : 0.0
        let amount: Double
        if dark && brightness < limit && brightness < 1 {
            amount = (limit - brightness) / (1 - brightness)
        } else if !dark && brightness > limit && brightness > 0 {
            amount = (brightness - limit) / brightness
        } else {
            amount = 0
        }
        let weight = max(0, min(1, amount))
        func channel(_ component: Double) -> Double {
            component * (1 - weight) + endpoint * weight
        }
        return Color(.sRGBLinear, red: channel(source.red), green: channel(source.green),
                     blue: channel(source.blue))
    }

    private struct Sample {
        let red: Double
        let green: Double
        let blue: Double

        init(_ value: Color.Resolved) {
            red = min(1, max(0, Double(value.linearRed)))
            green = min(1, max(0, Double(value.linearGreen)))
            blue = min(1, max(0, Double(value.linearBlue)))
        }

        var luminance: Double {
            0.2126 * red + 0.7152 * green + 0.0722 * blue
        }
    }
}
