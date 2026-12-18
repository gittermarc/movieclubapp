import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct FilmPollRecommendationBoundaryTests {
    @Test func aUniqueEveningNeedsExplicitTargetingAndReselectionAfterAmbiguity() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f, hasTarget: false)
            let model = round.model
            let none = round.snapshot()
            #expect(model.targetEvents.map(\.id) == [f.event.id])
            #expect(model.currentEvent == nil && model.draft.eventID == nil)
            #expect(none.request.input == nil && none.request.issue != nil)
            model.selectEvent(f.event.id)
            let selected = round.snapshot()
            #expect(none.request.key != selected.request.key)
            #expect(selected.request.input != nil && !model.targetIsConfirmed)

            let event = try f.currentPlanningEvent()
            f.nights.eventsByGroup[f.group] = [event, event]
            #expect(model.currentEvent == nil && round.snapshot().request.input == nil)
            f.nights.eventsByGroup[f.group] = [event]
            let restored = round.snapshot()
            #expect(model.currentEvent == event && model.targetWasInvalidated)
            #expect(restored.request.input == nil && restored.request.issue != nil)
            #expect(!selected.toggle(round.action.id, search: ""))
            model.selectEvent(event.id)
            let reselected = round.snapshot()
            #expect(reselected.request.input != nil && !model.targetIsConfirmed)
            #expect(reselected.request.key != selected.request.key)
            #expect(!selected.toggle(round.action.id, search: ""))
            #expect(model.draft.selectedMovieIDs.isEmpty)
        }
    }

    @Test func aUniqueEveningOwnedByAnotherMemberIsNotAnEligibleTarget() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            var other = try f.currentPlanningEvent()
            other.proposerUserId = f.namesake.id
            f.nights.eventsByGroup[f.group] = [other]
            let model = FilmPollUISupport.creation(f, eventID: other.id)
            let picker = MovieNightPollPickerSnapshot(model: model, filters: round.filters, search: "")
            #expect(model.currentEvent == other && !model.targetWasInvalidated)
            #expect(model.canEdit && model.targetEvents.isEmpty)
            #expect(picker.request.input == nil && picker.request.issue != nil)
            #expect(!model.targetIsConfirmed && model.draft.selectedMovieIDs.isEmpty)
        }
    }

    @Test(arguments: ["permission", "retirement", "completion", "profile", "group"])
    func aRenderedChoiceLosesItsAuthorityEvenAfterReturningToTheSameIDs(change: String) async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let before = round.snapshot()
            try #require(before.request.input != nil)
            switch change {
            case "permission": f.control.allowed = false
            case "retirement":
                let identity = try #require(round.model.presentationIdentity)
                identity.retire()
                #expect(round.model.openingAuthority.isCurrent)
            case "completion":
                let event = try f.currentPlanningEvent()
                f.nights.eventsByGroup[f.group] = [try CompletionTestData.completed(event)]
            case "profile":
                f.users.selectedUser = f.namesake
                f.users.selectedUser = f.member
            default:
                f.activate("completion-other")
                f.activate(f.group)
            }
            round.updateSource()
            let current = round.snapshot()
            #expect(before.request.key != current.request.key)
            #expect(current.request.input == nil)
            #expect(!before.toggle(round.action.id, search: ""))
            #expect(round.model.draft.selectedMovieIDs.isEmpty && round.model.submission == nil)
        }
    }

    @Test func transferRejectsTheOldSelectionAndRemovesTheFilmFromNewCalculations() async throws {
        try await withPlanningFixture { f in
            let round = try await FilmPollRecommendationFixture(f)
            let before = round.snapshot()
            let input = try #require(before.request.input)
            #expect(input.calculate().orderedIDs.first == round.action.id)
            let move = f.movies.addMovie(round.action, to: .watched, selectedUser: f.member)
            try #require(move?.didInsert == true)
            #expect(!before.toggle(round.action.id, search: ""))
            round.updateSource()
            let current = round.snapshot()
            let updated = try #require(current.request.input)
            #expect(before.request.key != current.request.key)
            #expect(updated.candidates.map(\.id) == [round.drama.id, round.comedy.id])
            #expect(!current.toggle(round.action.id, search: ""))
            #expect(round.model.draft.selectedMovieIDs.isEmpty)
        }
    }
}
