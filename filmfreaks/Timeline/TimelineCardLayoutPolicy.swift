internal import SwiftUI

nonisolated enum TimelineCardLayoutMode: Equatable {
    case overlay
    case stacked
    case sideBySide
}

/// Uses the card's offered width and the native, unconstrained information height.
/// No screen/device assumptions and no text truncation to make an overlay fit.
nonisolated enum TimelineCardLayoutPolicy {
    static func mode(
        width: CGFloat,
        informationHeight: CGFloat?,
        posterAspectRatio: CGFloat,
        textScale: CGFloat,
        largeText: Bool,
        accessibilityText: Bool,
        padding: CGFloat,
        spacing: CGFloat
    ) -> TimelineCardLayoutMode {
        guard width.isFinite, width > 0, !accessibilityText else { return .stacked }
        let scale = max(1, textScale)
        if width >= 240 + 320 * scale + 2 * padding + spacing { return .sideBySide }
        guard !largeText, width >= 300,
              let informationHeight, informationHeight.isFinite else { return .stacked }
        let posterHeight = width / validAspectRatio(posterAspectRatio)
        return informationHeight <= min(posterHeight * 0.36, 150 * scale) ? .overlay : .stacked
    }

    static func posterSize(width: CGFloat, mode: TimelineCardLayoutMode, aspectRatio: CGFloat) -> CGSize {
        let available = width.isFinite ? max(0, width) : 0
        let posterWidth: CGFloat
        switch mode {
        case .overlay: posterWidth = available
        case .stacked: posterWidth = min(available, 360)
        case .sideBySide: posterWidth = min(280, max(220, available * 0.32))
        }
        return CGSize(width: posterWidth, height: posterWidth / validAspectRatio(aspectRatio))
    }

    private static func validAspectRatio(_ value: CGFloat) -> CGFloat {
        value.isFinite && value > 0 ? value : 2.0 / 3.0
    }
}
