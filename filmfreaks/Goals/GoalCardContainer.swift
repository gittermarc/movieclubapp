//
//  GoalCardContainer.swift
//  filmfreaks
//

internal import SwiftUI

/// Simple card wrapper used by Goals screens.
/// Avoids duplicating background/rounding/shadow styling.
struct GoalCardContainer<Content: View>: View {

    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance
    let cornerRadius: CGFloat
    let content: Content

    init(cornerRadius: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.cornerRadius = cornerRadius
        self.content = content()
    }

    var body: some View {
        content
            .padding(.all, theme.palette == nil ? nil : appearance?.settings.metrics.cardPadding)
            .modifier(MovieDetailSurface(radius: cornerRadius))
            .shadow(color: theme.palette == nil ? Color.black.opacity(0.03) : .clear, radius: 3, x: 0, y: 1)
    }
}
