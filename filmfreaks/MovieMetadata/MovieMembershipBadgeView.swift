//
//  MovieMembershipBadgeView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieMembershipBadgeView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.self) private var environment
    private var reader = AppearancePaletteReader()

    let state: MovieMetadataMembershipState
    private let title: String

    init(state: MovieMetadataMembershipState, title: String? = nil) {
        self.state = state
        self.title = title ?? state.title
    }

    var body: some View {
        let palette = reader.current ?? reader.palette(for: displaySettings)
        let colors = palette.membershipColors(for: state, in: environment)
        let shape = RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 4) {
                symbol
                Text(title)
            }
            .fixedSize(horizontal: true, vertical: true)
            VStack(alignment: .leading, spacing: 4) {
                symbol
                Text(title).fixedSize(horizontal: false, vertical: true)
            }
        }
        .font(.caption2.weight(.semibold))
        .lineLimit(nil)
        .multilineTextAlignment(.leading)
        .foregroundStyle(colors.foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(colors.fill, in: shape)
        .overlay {
            if palette.accessibility.increasedContrast {
                shape.strokeBorder(colors.foreground, lineWidth: 2)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(.isStaticText)
    }

    private var symbol: some View {
        Image(systemName: state.systemImage)
            .accessibilityHidden(true)
    }
}

extension AppearancePalette {
    /// Opaque fills isolate the text and symbol from both artwork and plain rows.
    func membershipColors(for state: MovieMetadataMembershipState, in environment: EnvironmentValues)
        -> AppearanceColorPair {
        switch state {
        case .current:
            return primaryAction ?? AppearanceColorPair(
                fill: accent, foreground: AppearanceAccentContrast.checkmark(on: accent, in: environment))
        case .watched:
            if style == .standard { return systemMembership(.green, in: environment) }
            return AppearanceColorPair(fill: softAccent, foreground: text)
        case .backlog:
            if style == .standard { return systemMembership(accent, in: environment) }
            return AppearanceColorPair(fill: inset, foreground: accent)
        case .missing:
            if style == .standard { return AppearanceColorPair(fill: Color(.tertiarySystemBackground), foreground: .primary) }
            return AppearanceColorPair(fill: card, foreground: metadata)
        }
    }

    private func systemMembership(_ ink: Color, in environment: EnvironmentValues) -> AppearanceColorPair {
        let fill = Color(.tertiarySystemBackground)
        let foreground = AppearanceAccentContrast.adjusted(ink, in: environment,
            dark: environment.colorScheme == .dark, increasedContrast: accessibility.increasedContrast,
            against: [fill])
        return AppearanceColorPair(fill: fill, foreground: foreground)
    }
}
