//
//  MovieDetailSaveToastView.swift
//  filmfreaks
//
//  Extracted from MovieDetailView.swift.
//

internal import SwiftUI

struct MovieDetailSaveToastView: View {
    let text: String
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .accessibilityHidden(true)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .multilineTextAlignment(.leading)
        }
        .foregroundStyle(theme.text)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(MovieRatingCardStyle.surface(.ultraThinMaterial, accessibility: accessibility,
                                                 palette: theme.palette))
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: Color.black.opacity(0.14), radius: 12, x: 0, y: 6)
        .padding(.horizontal, 16)
    }
}

#Preview {
    MovieDetailSaveToastView(text: "Bewertung gespeichert")
        .padding()
}
