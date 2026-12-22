internal import SwiftUI
internal import UIKit

struct AppearancePresetPickerRow: View {
    private typealias Preset = DisplaySettings.AppearancePreset
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    @MovieDetailAccessibility private var accessibility
    @State private var visiblePreset: Preset?
    var reader = AppearancePaletteReader()

    var body: some View {
        let palette = reader.palette(for: displaySettings)
        let active = displaySettings.currentPreset
        let large = size.isAccessibilitySize
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Preset.allCases) { preset in
                        AppearancePresetCard(preset: preset, isSelected: active == preset) {
                            apply(preset)
                        }
                        .containerRelativeFrame(.horizontal) { width, _ in
                            AppearancePresetLayout.cardWidth(viewport: width, large: large)
                        }
                        .id(preset)
                    }
                }
                .scrollTargetLayout()
                .padding(5)
            }
            .scrollPosition(id: $visiblePreset, anchor: .center)
            .onChange(of: active, initial: true) { _, selected in
                if let selected { visiblePreset = selected }
            }
            .accessibilityIdentifier("appearance.presets")

            VStack(alignment: .leading, spacing: 4) {
                Label(active?.title ?? "Individuell", systemImage: active == nil ? "slider.horizontal.3" : "checkmark.circle.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.text)
                Text(active?.subtitle ?? "Deine persönlichen Einstellungen sind aktiv.")
                    .font(.footnote)
                    .foregroundStyle(palette.metadata)
            }
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Aktives Preset")
            .accessibilityValue(active?.title ?? "Individuell")
            .accessibilityIdentifier("appearance.preset.active")
        }
        .padding(.vertical, 4)
    }

    private func apply(_ preset: Preset) {
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        if accessibility.reduceMotion {
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) { displaySettings.applyPreset(preset) }
        } else {
            withAnimation(.snappy) { displaySettings.applyPreset(preset) }
        }
    }
}

nonisolated enum AppearancePresetLayout {
    static func cardWidth(viewport: CGFloat, large: Bool) -> CGFloat {
        let available = max(44, viewport - 12)
        return min(available, large ? 460 : min(340, max(236, viewport * 0.87)))
    }
}
