internal import SwiftUI

/// Measure the tallest piece of copy at the actual width. Paging stays native
/// and the surrounding sheet can scroll vertically at large text sizes.
struct QuickStartPager: View {
    @Binding var page: Int
    @MovieDetailTheme private var theme

    var body: some View {
        ZStack { pages }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 260)
            .hidden()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .overlay {
                TabView(selection: $page) { pages }
                    .tabViewStyle(.page(indexDisplayMode: .always))
                    .indexViewStyle(.page(backgroundDisplayMode: theme.palette == nil ? .automatic : .always))
            }
    }

    @ViewBuilder private var pages: some View {
        QuickStartPage(
            icon: "person.3.sequence.fill",
            title: "Erstmal eine Gruppe",
            text: "Erstelle eine Gruppe oder tritt einer bestehenden bei. So bleiben Filme & Bewertungen sauber getrennt."
        )
        .tag(0)
        QuickStartPage(
            icon: "person.3.fill",
            title: "Mitglieder hinzufügen",
            text: "Füg die Leute hinzu, die bewerten sollen. Sonst heißt am Ende jeder „Unbekannt“ – und das ist nur bei Thrillern cool."
        )
        .tag(1)
        QuickStartPage(
            icon: "magnifyingglass",
            title: "Ersten Film reinwerfen",
            text: "Suche auf TMDb und füge Filme zu „Gesehen“ oder in den Backlog hinzu. Ab dann läuft’s von allein."
        )
        .tag(2)
    }
}

private struct QuickStartPage: View {
    let icon: String
    let title: String
    let text: String
    @MovieDetailTheme private var theme

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(theme.palette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.tint))
                .accessibilityHidden(true)
            Text(title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .padding(.horizontal, 10)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 18)
        .padding(.bottom, 54)
        .padding(.horizontal, 18)
    }
}
