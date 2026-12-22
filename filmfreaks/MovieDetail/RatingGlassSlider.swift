//
//  RatingGlassSlider.swift
//  filmfreaks
//
//  Discrete, accessible full-width slider used by the rating editor.
//

internal import SwiftUI

struct RatingGlassSlider: View {
    @MovieRatingScoreStyle private var scoreStyle
    @Environment(\.movieClubAppearance) private var appearance
    @Environment(\.dynamicTypeSize) private var typeSize

    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    let unselectedValue: Int
    let unselectedText: String
    let valueText: (Int) -> String
    let accentColor: (Int) -> Color
    let spectrumColors: [Color]
    let accessibilityIdentifier: String
    let onValueChanged: () -> Void

    init(
        title: String,
        value: Binding<Int>,
        range: ClosedRange<Int>,
        unselectedValue: Int,
        unselectedText: String,
        valueText: @escaping (Int) -> String,
        accentColor: @escaping (Int) -> Color,
        spectrumColors: [Color] = [],
        accessibilityIdentifier: String = "",
        onValueChanged: @escaping () -> Void
    ) {
        self.title = title
        _value = value
        self.range = range
        self.unselectedValue = unselectedValue
        self.unselectedText = unselectedText
        self.valueText = valueText
        self.accentColor = accentColor
        self.spectrumColors = spectrumColors
        self.accessibilityIdentifier = accessibilityIdentifier
        self.onValueChanged = onValueChanged
    }

    var body: some View {
        let colors = scoreStyle
        let settings = colors.palette == nil ? nil : appearance?.settings
        let raw = accentColor(value)
        let badge = spectrumColors.isEmpty
            ? colors.criterionBadge(tint: raw, selected: !isUnselected)
            : colors.badge(color: raw, selected: !isUnselected)
        let track = spectrumColors.isEmpty
            ? colors.criterionMark(tint: raw, active: !isUnselected)
            : (isUnselected ? colors.neutral : colors.ink(raw))
        VStack(alignment: .leading, spacing: settings?.metrics.cardInnerSpacing ?? 10) {
            header(badge, radius: settings?.pillCornerRadius ?? 10, high: colors.accessibility.increasedContrast)
                .foregroundStyle(colors.text)
                .accessibilityHidden(true)

            VStack(spacing: 3) {
                Slider(
                    value: sliderValue,
                    in: Double(range.lowerBound)...Double(range.upperBound),
                    step: 1
                )
                .tint(track)
                .padding(.horizontal, 6)
                .frame(minHeight: 44)
                .background(MovieRatingCardStyle.surface(.ultraThinMaterial,
                    accessibility: colors.accessibility, palette: colors.palette, inset: true), in: Capsule())
                .overlay {
                    if colors.accessibility.increasedContrast {
                        Capsule().strokeBorder(colors.neutral, lineWidth: 2)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(title)
                .accessibilityValue(displayedValueText)
                .accessibilityHint("Zum Ändern nach links oder rechts streichen.")
                .accessibilityIdentifier(accessibilityIdentifier)

                // Keep the original spectrum clear of the adjustable track and thumb.
                if !spectrumColors.isEmpty {
                    LinearGradient(colors: spectrumColors, startPoint: .leading, endPoint: .trailing)
                        .frame(height: colors.accessibility.increasedContrast ? 5 : 3)
                        .clipShape(Capsule())
                        .padding(.horizontal, 12)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }

            let hints = typeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 8))
            hints {
                Text(unselectedText)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                Text("Tippen oder ziehen")
            }
            .font(.caption2)
            .foregroundStyle(colors.neutral)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(settings?.metrics.cardPadding ?? 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieRatingCardFrame(tint: track, radius: settings?.cardCornerRadius ?? 18))
    }

    private func header(_ pair: AppearanceColorPair, radius: CGFloat, high: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let label = Text(displayedValueText)
            .font(.caption.weight(.bold))
            .foregroundStyle(pair.foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(pair.fill, in: shape)
            .overlay {
                if high {
                    shape.strokeBorder(pair.foreground, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
        return ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(title).fixedSize()
                Spacer(minLength: 8)
                label.fixedSize()
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                label
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline.weight(.semibold))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var isUnselected: Bool {
        value == unselectedValue
    }

    var displayedValueText: String {
        isUnselected ? unselectedText : valueText(value)
    }

    private var sliderValue: Binding<Double> {
        Binding(
            get: { Double(value) },
            set: { newValue in
                let roundedValue = Int(newValue.rounded())
                let clampedValue = min(range.upperBound, max(range.lowerBound, roundedValue))

                guard clampedValue != value else {
                    return
                }

                value = clampedValue
                onValueChanged()
            }
        )
    }
}
