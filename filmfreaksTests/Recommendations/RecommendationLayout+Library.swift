#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

extension RecommendationLayout {
    func checkLibrary() async throws {
        typealias Club = MovieTasteClubFixture
        let rig = try MovieFeedbackTestRig(groupID: Club.group)
        defer {
            rig.movies.persistence.flushPendingWritesForTesting()
            rig.dispose()
        }
        var movie = Club.film(80, [])
        movie.title = title
        movie.posterPath = "/layout.png"
        movie.watchedDate = nil
        rig.movies.backlogMovies = [movie]
        let history = Club.history
        rig.movies.movies = history
        rig.users.users = [Club.strict, Club.frequent]
        let source = try #require(MovieTasteSource.capture(
            movies: rig.movies, users: rig.users, expected: rig.movies.ratingWriteContext,
            memberActivationID: rig.users.groupActivationID
        ))
        let ranked = MovieBacklogRanking.make(source: source, backlog: [movie], watched: history,
                                              ordered: [ContentMovieItem(movie: movie)])
        let reason = try #require(ranked.items.first?.clubMatch?.reason)
        try #require(ranked.hasEvidence)

        for style in MovieViewStyle.allCases {
            var actions: [Part] = [.filterSort, .displayStyle, .movieLink]
            if style != .posterGrid { actions.append(.rate) }
            if style != .cards { actions.append(.compactWhy) }
            try await measure("Backlog \(style)", actions: actions,
                              texts: style == .cards ? [.heading, .backlogReason] : [.heading]) {
                RecommendationLibraryHost(style: style, items: ranked.items, hasEvidence: ranked.hasEvidence)
                    .environmentObject(rig.movies)
                    .environmentObject(rig.users)
            }
        }
        try await measure("Warum geöffnet", actions: [.compactWhy], texts: [.backlogReason]) {
            ContentBacklogReasonView(probingExpanded: movie.id, title: movie.title, reason: reason)
                .frame(maxWidth: size.isAccessibilitySize ? 200 : display.posterGridMetrics.minColumnWidth)
        }
    }
}

private struct RecommendationLibraryHost: View {
    let style: MovieViewStyle
    let items: [ContentMovieItem]
    let hasEvidence: Bool
    @EnvironmentObject private var display: DisplaySettings
    @EnvironmentObject private var users: UserStore
    @FocusState private var focused: Bool
    @State private var anchor: UUID?

    var body: some View {
        VStack {
            ContentControlsBarView(metrics: display.metrics, selectedSort: .constant(.titleAZ),
                filterByUser: .constant(nil), users: users.users, filterLabelText: "Alle", filterHintText: nil,
                viewStyleRaw: .constant(style.rawValue), selectedViewStyle: style,
                selectedMode: .backlog, clubOrder: .constant(true))
            ContentMainAreaView(
                hasAnyMoviesInCurrentGroup: true, selectedMode: .constant(.backlog), selectedViewStyle: style,
                watchedListItems: [], backlogListItems: items, watchedGridItems: [], backlogGridItems: items,
                watchedSearchText: .constant(""), backlogSearchText: .constant(""),
                shouldShowListSearchBar: false, listSearchPlaceholder: "Suchen", activeListSearchText: .constant(""),
                listSearchIsFocused: $focused, metrics: display.metrics, draftStore: nil, onRateMovie: { _ in },
                onRefresh: {}, onOpenSearch: {}, onOpenUsers: {}, onOpenGroupSettings: {}, onOpenMovie: { _ in },
                scrollPositionID: $anchor, backlogHasEvidence: hasEvidence
            )
        }
    }
}
#endif
