//
//  MovieSearchToastView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchToastView: View {
    @MovieSearchTheme private var theme
    let message: String
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(theme.action)
                .accessibilityHidden(true)
            Text(message)
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .fontDesign(displaySettings.preferredFontDesign)
        .background {
            if let surface = theme.palette {
                surface.card
            } else if accessibility.reduceTransparency || accessibility.increasedContrast {
                Color(.secondarySystemBackground)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
        .overlay {
            if theme.palette != nil || accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                    .strokeBorder(theme.palette?.controlOutline ?? .primary, lineWidth: accessibility.increasedContrast ? 2 : 1)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
