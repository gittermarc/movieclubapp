internal import SwiftUI

/// The only selection input is the visible, activation-checked split destination.
private nonisolated struct LibraryDetailKey: EnvironmentKey {
    static var defaultValue: UUID? { nil }
}

extension EnvironmentValues {
    var libraryDetailID: UUID? {
        get { self[LibraryDetailKey.self] }
        set { self[LibraryDetailKey.self] = newValue }
    }
}

@propertyWrapper
struct ContentLibraryTheme: DynamicProperty {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.libraryDetailID) private var detailID
    private var reader = AppearancePaletteReader()

    init() {}

    var wrappedValue: ContentLibraryStyle {
        let surface = reader.customPalette(for: display)?.shellSurface
        return ContentLibraryStyle(display: display, palette: surface, detailID: detailID)
    }
}

/// A view-only projection. Neither the filter snapshot nor image requests use these values.
struct ContentLibraryStyle {
    let palette: AppearancePalette?
    let cards: Bool
    let metrics: DisplaySettings.LayoutMetrics
    let radius: CGFloat
    let posterRadius: CGFloat
    let detailID: UUID?

    init(display: DisplaySettings, palette: AppearancePalette?, detailID: UUID? = nil) {
        self.palette = palette?.shellSurface
        self.cards = display.cardStyle == .cards
        self.metrics = display.metrics
        self.radius = display.cardCornerRadius
        self.posterRadius = display.posterCornerRadius
        self.detailID = detailID
    }

    var text: Color { palette?.text ?? .primary }
    var metadata: Color { palette?.metadata ?? .secondary }
    var canvas: Color { palette?.canvas ?? .clear }
    var highContrast: Bool { palette?.accessibility.increasedContrast == true }
    var divider: Color? {
        guard !cards, let palette else { return nil }
        return highContrast ? palette.separator : palette.decorativeLine
    }

    func isSelected(_ id: UUID) -> Bool { palette != nil && id == detailID }

    func edge(for id: UUID) -> Color? {
        guard let palette else { return nil }
        if isSelected(id) { return palette.controlOutline }
        guard cards else { return nil }
        return highContrast ? palette.controlOutline : palette.decorativeLine
    }

    func usesCard(_ style: MovieViewStyle) -> Bool {
        cards && (style != .posterGrid || palette != nil)
    }

    static func gridMinimum(_ grid: DisplaySettings.PosterGridMetrics, size: DynamicTypeSize) -> CGFloat {
        size.isAccessibilitySize ? max(200, grid.minColumnWidth) : grid.minColumnWidth
    }
}
