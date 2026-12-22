//
//  ParticipantStatusPill.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

internal import SwiftUI

struct ParticipantStatusPill: View {

    enum Status {
        case pending
        case accepted
        case declined
        case needsAnswer

        var title: String {
            switch self {
            case .pending: return "Offen"
            case .accepted: return "Dabei"
            case .declined: return "Nein"
            case .needsAnswer: return "Erneute Antwort nötig"
            }
        }

        var systemImage: String {
            switch self {
            case .pending: return "hourglass"
            case .accepted: return "checkmark"
            case .declined: return "xmark"
            case .needsAnswer: return "arrow.clockwise.circle"
            }
        }
    }

    let name: String
    let status: Status
    var paletteReader = AppearancePaletteReader()

    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        let surface = paletteReader.customPalette(for: displaySettings)?.shellSurface
        let pair = surface.map { status.colors(in: $0) }
        let shape = RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius, style: .continuous)
        MovieNightAdaptiveRow(primaryMinimum: 90, spacing: 8,
            forceVertical: textSize.isAccessibilitySize, direction: direction) {
            Text(name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(surface?.text ?? .primary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                Image(systemName: status.systemImage)
                    .font(.caption.weight(.semibold))
                    .symbolRenderingMode(surface == nil ? .hierarchical : .monochrome)
                    .accessibilityHidden(true)

                Text(status.title)
                    .font(.caption.weight(.semibold))
            }
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(pair?.foreground ?? .primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background {
                if let pair { shape.fill(pair.fill) }
                else { Capsule(style: .circular).fill(background) }
            }
            .overlay {
                if let surface {
                    shape.strokeBorder(surface.controlOutline,
                        style: StrokeStyle(lineWidth: surface.accessibility.increasedContrast ? 2 : 1,
                                           dash: status == .pending ? [4, 3] : []))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name): \(status.title)")
    }

    private var background: Color {
        switch status {
        case .pending, .needsAnswer:
            return Color.primary.opacity(0.06)
        case .accepted:
            return displaySettings.tintColor.opacity(0.16)
        case .declined:
            return Color.red.opacity(0.12)
        }
    }
}

extension ParticipantStatusPill.Status {
    func colors(in palette: AppearancePalette) -> AppearanceColorPair {
        switch self {
        case .accepted: return palette.selection
        case .needsAnswer: return AppearanceColorPair(fill: palette.dateSurface, foreground: palette.text)
        case .pending: return AppearanceColorPair(fill: palette.inset, foreground: palette.metadata)
        case .declined: return AppearanceColorPair(fill: palette.inset, foreground: palette.text)
        }
    }
}
