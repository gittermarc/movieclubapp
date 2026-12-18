#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

extension RecommendationLayout {
    var hit: TMDbMovieResult {
        TMDbMovieResult(id: 201, title: title, release_date: "2025-11-20", vote_average: 6.5,
                        poster_path: "/layout.png", genre_ids: [28])
    }

    func checkDiscovery() async throws {
        typealias Example = MovieSearchPerspectiveExamples
        let rig = try MovieFeedbackTestRig()
        defer {
            rig.movies.persistence.flushPendingWritesForTesting()
            rig.dispose()
        }
        Example.prepare(rig.movies, rig.users)
        let feedback = rig.makeStore()
        _ = try await rig.loadedContext(feedback)
        let window = MovieSearchFeedbackWindow(rig, feedback)
        defer { window.close() }
        let index = try await window.open()
        let request = window.source.calls[index].request
        try #require(request.seedPlan.ids == [11, 12])
        let response = try MovieRecommendationFixture.response([[hit], [hit]], seeds: [11, 12])
        let deadline = window.probe.now.addingTimeInterval(120)
        let stored = MovieDiscoveryStoredResponse(response: response, freshness: .fresh,
                                                  freshUntil: deadline, usableUntil: deadline)
        try await window.finish(index, .loaded(stored.value(for: request)))
        try await measureShelf(window)
        try Example.select(.personal, model: window.model, collection: window.collection)
        try await window.reproject()
        let context = window.collection.actionContext
        window.model.toggleClubMode(from: .standard, context: context)
        try #require(window.model.clubMode == .explore)
        try await measureShelf(window)
    }

    private func measureShelf(_ window: MovieSearchFeedbackWindow) async throws {
        let row = try #require(window.row)
        let cards = try #require(window.model.clubCards)
        let item = try MovieSearchPerspectiveExamples.item(window.model, id: hit.id)
        let explanation = try #require(item.explanation)
        try #require(!explanation.details.isEmpty)
        let model = window.model
        let context = window.collection.actionContext
        model.updateShelfAnchor(hit.id, for: row.kind, cards: cards, context: context)
        let key = row.kind.rawValue
        try #require(model.acceptsCard(item, action: .hide, context: context))
        let anchor = Binding<Int?>(get: { model.shelfScrollPositionIDs[key] }, set: {
            model.updateShelfAnchor($0, for: row.kind, cards: cards, context: context)
        })
        try await measure("Entdecken \(cards.perspective)",
                          actions: [.refresh, .club, .personal, .variety, .searchDetail,
                                    .searchEvidence, .searchBacklog, .searchMenu],
                          texts: [.privacy, .searchReason]) {
            MovieSearchIdleContentView(
                viewState: .resolve(query: "", recentQueries: [], isLoading: model.isLoading,
                    hasResults: false, isSearchFieldFocused: false, shouldShowRecommendations: true),
                recentQueries: [], discoveryRows: [row], clubCards: cards, canHide: model.discoveryFeedback.canHide,
                scrollPositionID: .constant(nil), shelfScrollPosition: { _ in anchor },
                membershipState: { result in
                    MovieSearchMembershipState(
                        isInWatched: window.collection.watched.contains {
                            MovieDiscoveryMembershipResolver.matches(result, movie: $0)
                        },
                        isInBacklog: window.collection.backlog.contains {
                            MovieDiscoveryMembershipResolver.matches(result, movie: $0)
                        })
                }, onRecentQueryTap: { _ in }, onClearHistory: {}, onRefreshDiscovery: { _ in },
                onToggleMode: { _ in }, onSelectPerspective: { _, _ in }, onCardAction: { _, _ in }
            )
        }
        #expect(model.shelfScrollPositionIDs[key] == hit.id)
        let details = explanation.details.indices.map { Part.evidenceLine($0) }
        try await measure("Weitere Gründe \(cards.perspective)",
                          actions: [.searchEvidence], texts: [.searchReason] + details) {
            MovieSearchClubReasonView(probingExpanded: hit.id, explanation: explanation)
                .frame(maxWidth: size.isAccessibilitySize ? 210 : 146)
        }
    }
}
#endif
