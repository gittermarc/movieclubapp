internal import SwiftUI

/// The reader's existing opaque fallback is shared by all rating surfaces.
enum MovieRatingCardStyle {
    static func surface(_ material: Material, accessibility: MovieDetailAccessibilitySettings) -> AnyShapeStyle {
        accessibility.reduceTransparency
            ? AnyShapeStyle(Color(.secondarySystemBackground))
            : AnyShapeStyle(material)
    }

    static func border(
        tint: Color,
        accessibility: MovieDetailAccessibilitySettings,
        emphasized: Bool = false
    ) -> Color {
        if accessibility.increasedContrast { return Color.primary.opacity(0.65) }
        return tint.opacity(emphasized ? 0.34 : 0.18)
    }
}

nonisolated enum MovieRatingAccessibility {
    static func criterionLabel(name: String, value: String, count: Int? = nil) -> String {
        let result = "\(name), \(value)"
        guard let count else { return result }
        return "\(result), \(count) \(count == 1 ? "Beitrag" : "Beiträge")"
    }

    static func metricLabel(title: String, value: String, count: Int) -> String {
        let spokenTitle = title.replacingOccurrences(of: " Ø", with: "mittel")
        let spokenValue = value.replacingOccurrences(of: " / ", with: " von ")
        return "\(spokenTitle), \(spokenValue), \(count) \(count == 1 ? "Wertung" : "Wertungen")"
    }
}
