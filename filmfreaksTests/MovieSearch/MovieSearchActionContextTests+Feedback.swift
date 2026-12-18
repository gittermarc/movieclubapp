import Foundation
import Testing
@testable import filmfreaks

extension MovieSearchActionContextTests {
    @Test func switchingMembersAndReturningToTheGroupNeverRevivesAnOldMenuOrUndo() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let saved = await store.hide(movieID: 201, context: profile)
        let entry = try #require(saved)
        let window = MovieSearchFeedbackWindow(rig, store)
        defer { window.close() }
        try await window.present(ids: [201, 202])
        #expect(window.cards == [202])
        let action = window.collection.actionContext
        let item = try MovieSearchPerspectiveExamples.item(window.model, id: 202)
        #expect(window.model.acceptsCard(item, action: .hide, context: action))

        rig.users.selectedUser = MovieTasteClubFixture.generous
        #expect(window.cards.isEmpty)
        #expect(!window.model.acceptsCard(item, action: .hide, context: action))
        let other = try await rig.loadedContext(store)
        let hidden = await store.hide(movieID: 202, context: other)
        try #require(hidden != nil)
        try await window.reproject()
        #expect(window.cards == [201])
        rig.users.selectedUser = nil
        try await window.reproject()
        #expect(window.cards == [201, 202])
        let anonymous = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
        let current = window.collection.actionContext
        #expect(!window.model.acceptsCard(anonymous, action: .hide, context: current))
        #expect(window.model.acceptsCard(anonymous, action: .detail, context: current))
        #expect(window.source.calls.count == 1)

        rig.activate("kino-west")
        rig.activate(MovieTasteClubFixture.group)
        #expect(window.cards.isEmpty)
        let reactivated = try await rig.loadedContext(store)
        #expect(reactivated.scope == profile.scope)
        #expect(reactivated != profile)
        let staleUndo = await store.undo(entry, context: profile)
        #expect(!staleUndo)
        #expect(store.entries == [entry])
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        window.model.bindDiscovery(to: window.collection, defaults: rig.resources.defaults, feedback: store)
        try await window.present(ids: [201, 202])
        #expect(window.cards == [202])
        #expect(!window.model.acceptsCard(item, action: .hide, context: window.collection.actionContext))
    }

    @Test func onlyTheOriginatingRecommendationMayHideAndAnUnrelatedHideKeepsOpenDetailsValid() async throws {
        let rig = try MovieFeedbackTestRig()
        defer { rig.dispose() }
        rig.movies.movies = MovieSearchPerspectiveExamples.sharedPlan
        let store = rig.makeStore()
        let profile = try await rig.loadedContext(store)
        let window = MovieSearchFeedbackWindow(rig, store)
        defer { window.close() }
        try await window.present(ids: [201, 202])
        let context = window.collection.actionContext
        let first = try MovieSearchPerspectiveExamples.item(window.model, id: 201)
        let other = try MovieSearchPerspectiveExamples.item(window.model, id: 202)
        let liveFirst = try #require(window.model.detailValidity(for: first, context: context))
        let liveOther = try #require(window.model.detailValidity(for: other, context: context))
        let saved = await store.hide(movieID: 201, context: profile)
        try #require(saved != nil)
        #expect(!liveFirst())
        #expect(liveOther())
        try await dataSafetyEventually("Only the second title should remain.") { window.cards == [202] }
        #expect(liveOther())
        #expect(!window.model.acceptsCard(other, action: .hide, context: context))
        let current = try MovieSearchPerspectiveExamples.item(window.model, id: 202)
        #expect(window.model.acceptsCard(current, action: .hide, context: context))
        window.model.toggleClubMode(from: .standard, context: context)
        #expect(!window.model.acceptsCard(current, action: .hide, context: context))
        #expect(!liveOther())
    }
}
