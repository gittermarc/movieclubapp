import Foundation
import Testing
@testable import filmfreaks

extension MovieSearchViewModelProgressRaceTests {
    nonisolated enum WhileClosed: CaseIterable, Sendable, Equatable {
        case unchanged, selection, removal, group
    }

    @Test(arguments: WhileClosed.allCases)
    func reconstitutedModalChecksEventsBetweenTwoPresentations(_ change: WhileClosed) async throws {
        typealias Club = MovieTasteClubFixture
        let kind = MovieSearchPerspectiveExamples.kind
        let transport = MovieSearchClubTestTransport()
        let window = try MovieSearchClubTestWindow(transport)
        defer { window.close() }
        MovieSearchPerspectiveExamples.prepare(window.movies, window.users)
        let model = window.model
        let oldContext = try await presentAndDismiss(window)
        try await dataSafetyEventually("The window must not keep the sheet's collection alive.") {
            model.discoveryBinding?.collection == nil
        }
        #expect(model.perspective == .personal)
        #expect(model.clubMode == .explore)
        #expect(model.shelfScrollPositionIDs[kind.rawValue] == 201)

        // No view observer or suspension point between the two changes.
        switch change {
        case .unchanged: break
        case .selection:
            window.users.selectedUser = Club.strict
            window.users.selectedUser = Club.generous
        case .removal:
            window.users.users = [Club.strict]
            window.users.users = [Club.strict, Club.generous]
        case .group:
            for name in ["kino-sued", Club.group] {
                window.movies.activateGroup(id: name, name: nil, refresh: false)
                window.users.activate(context: window.movies.ratingWriteContext)
            }
            #expect(window.movies.ratingWriteContext.activationID != oldContext.writeContext.activationID)
            MovieSearchPerspectiveExamples.prepare(window.movies, window.users)
        }
        if change != .unchanged {
            #expect(model.perspective == .club)
            #expect(model.clubMode == .standard)
            #expect(model.shelfScrollPositionIDs[kind.rawValue] == nil)
            #expect(model.discoveryRead == nil)
            #expect(model.discoveryStates[kind]?.value == nil)
        }

        let next = MovieSearchCollection(store: window.movies, userStore: window.users)
        model.bindDiscovery(to: next, defaults: window.store.defaults)
        model.resume()
        await model.loadBoundDiscoveryIfNeeded(isSearchFieldFocused: false)
        #expect(!next.isCurrent(oldContext))
        #expect(window.users.selectedUser?.id == Club.generous.id)
        if change == .unchanged {
            #expect(model.perspective == .personal)
            #expect(model.clubMode == .explore)
            #expect(model.shelfScrollPositionIDs[kind.rawValue] == 201)
            #expect(window.ranked.map(\.result.id) == [202, 201])
        } else {
            #expect(model.perspective == .club)
            #expect(window.ranked.map(\.result.id) == [201, 202])
            #expect(window.ranked.first?.testedMatches.first?.signal.hasConflict == true)
        }
        #expect(transport.calls == [11, 12])
        withExtendedLifetime(next) {}
    }

    /// Just like MovieSearchSheetView, only the presentation owns this collection.
    private func presentAndDismiss(_ window: MovieSearchClubTestWindow) async throws -> MovieSearchActionContext {
        let modal = MovieSearchCollection(store: window.movies, userStore: window.users)
        let context = modal.actionContext
        let model = window.model
        model.bindDiscovery(to: modal, defaults: window.store.defaults)
        await window.load()
        try MovieSearchPerspectiveExamples.select(.personal, model: model, collection: modal)
        await window.load(kind: .personalizedRecommendations)
        model.toggleClubMode(from: .standard, context: context)
        model.updateShelfAnchor(201, for: .personalizedRecommendations, cards: model.clubCards, context: context)
        try #require(window.ranked.map(\.result.id) == [202, 201])
        model.suspend()
        withExtendedLifetime(modal) {}
        return context
    }
}
