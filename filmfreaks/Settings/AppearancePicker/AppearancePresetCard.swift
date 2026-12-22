internal import SwiftUI

struct AppearancePresetCard: View {
    let preset: DisplaySettings.AppearancePreset
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var hostScheme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let config = preset.configuration
        let motion = !accessibility.reduceMotion
        Button(action: action) {
            AppearancePresetCardLabel(preset: preset, selected: isSelected)
                .environment(\.colorScheme, config.colorScheme.resolved ?? hostScheme)
                .fontDesign(config.fontDesign.design)
                .overlay {
                    // This outer edge resolves in the surrounding list's own scheme.
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(Color.primary, lineWidth: isSelected ? 1.5 : 0)
                        .padding(-1.5)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .scaleEffect(isSelected && motion ? 1.01 : 1)
                .animation(motion ? .snappy(duration: 0.25) : nil, value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: preset.appearanceLabel))
        .accessibilityHint("Wendet das Design an und behält den gewählten Bewertungsmaßstab bei.")
        .accessibilityValue(isSelected ? "Ausgewählt" : "Nicht ausgewählt")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("appearance.preset.\(preset.rawValue)")
    }
}

private struct AppearancePresetCardLabel: View {
    let preset: DisplaySettings.AppearancePreset
    let selected: Bool
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.self) private var environment
    @MovieDetailAccessibility private var access

    var body: some View {
        let config = preset.configuration
        let metrics = DisplaySettings.LayoutMetrics(density: config.uiDensity)
        let style = AppearancePresetCardStyle(preset: preset, settings: display,
                                              environment: environment, access: access)
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        VStack(alignment: .leading, spacing: metrics.cardInnerSpacing) {
            HStack(spacing: 8) {
                Image(systemName: preset.systemImage)
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(style.marker.fill)
                Spacer(minLength: 0)
                AppearancePresetOrnament(style: config.surfaceStyle, color: style.decoration)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(style.marker.foreground)
                        .frame(width: 26, height: 26)
                        .background(style.marker.fill, in: Circle())
                }
            }
            .frame(minHeight: 28)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(preset.title).font(.title3.bold())
                Text(preset.subtitle).font(.subheadline).foregroundStyle(style.details)
            }
            .fixedSize(horizontal: false, vertical: true)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 7) { tags(style) }.fixedSize()
                VStack(alignment: .leading, spacing: 5) { tags(style) }
            }
            .padding(.top, 3)
        }
        .foregroundStyle(style.text)
        .padding(metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(style.background, in: shape)
        .overlay {
            shape.strokeBorder(selected || access.increasedContrast ? style.outline : style.line,
                               lineWidth: selected ? 3 : (access.increasedContrast ? 1.5 : 1))
                .allowsHitTesting(false)
        }
    }

    private func tags(_ style: AppearancePresetCardStyle) -> some View {
        ForEach(preset.appearanceTags, id: \.self) { tag in
            Text(tag)
                .font(.caption.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(style.tag, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}
