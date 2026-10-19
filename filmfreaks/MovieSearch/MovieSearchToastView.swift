//
//  MovieSearchToastView.swift
//  filmfreaks
//

internal import SwiftUI

struct MovieSearchToastView: View {
    let message: String
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .fontDesign(displaySettings.preferredFontDesign)
        .background {
            if accessibility.reduceTransparency {
                Color(.secondarySystemBackground)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius)
                    .strokeBorder(Color.primary, lineWidth: 1.5)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
