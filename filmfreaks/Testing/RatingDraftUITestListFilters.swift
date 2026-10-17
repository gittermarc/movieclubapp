#if DEBUG
internal import SwiftUI

/// Production filter controls and independent reset actions, mounted around the
/// real snapshot model. The fixture only supplies store/input bindings.
@MainActor
struct RatingDraftUITestListFilters: View {
    @ObservedObject var fixture: RatingDraftUITestFixture
    let visibleCount: Int
    @Binding var viewStyle: MovieViewStyle
    @FocusState private var searchIsFocused: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text("Offline-Test").accessibilityIdentifier("rating.fixture.ready")
            HStack {
                Text("Sichtbare Filme: \(visibleCount)")
                    .accessibilityIdentifier("rating.fixture.visibleCount")
                Spacer()
                Text(fixture.showsBacklog ? "Backlog" : "Gesehen")
                    .accessibilityIdentifier("rating.fixture.activeList")
            }
            .font(.caption)
            Text(fixture.personalFilter == .missingOwnRating ? "Meine Bewertung fehlt" : "Alle")
                .accessibilityIdentifier("rating.fixture.personalFilter")
                .font(.caption)
            ContentControlsBarView(
                metrics: fixture.displaySettings.metrics,
                selectedSort: Binding(
                    get: { fixture.sortsDescending ? .titleZA : .titleAZ },
                    set: { fixture.sortsDescending = $0 == .titleZA }
                ),
                filterByUser: Binding(
                    get: { fixture.personFilter },
                    set: { fixture.filterByUser = $0 }
                ),
                users: fixture.userStore.users,
                filterLabelText: fixture.personFilter?.name ?? "Alle Mitglieder",
                filterHintText: nil,
                viewStyleRaw: Binding(
                    get: { viewStyle.rawValue },
                    set: { viewStyle = MovieViewStyle(rawValue: $0) ?? .cards }
                ),
                selectedViewStyle: viewStyle,
                selectedMode: fixture.showsBacklog ? .backlog : .watched,
                personalRatingFilter: $fixture.personalFilter,
                activeSearchText: $fixture.searchText
            )
            TextField("Filme durchsuchen", text: $fixture.searchText)
                .textFieldStyle(.roundedBorder)
                .focused($searchIsFocused)
                .submitLabel(.search)
                .onSubmit { searchIsFocused = false }
                .accessibilityIdentifier("rating.fixture.search")
        }
        .padding(.horizontal)
    }
}
#endif
