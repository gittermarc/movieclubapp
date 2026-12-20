#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPreviewStoreTests {
    private typealias Club = YearInReviewHistory

    @Test func aSameTurnProfileRoundTripCancelsThePersonalJobAndCannotRestoreAnImage() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        try await model.openPersonalYear()
        let token = try model.chooseHistoryCardExtras(.personal)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        setup.users.selectedUser = Club.b
        setup.users.selectedUser = Club.a
        #expect(first.isCancelled)
        #expect(model.perspective == .club)
        model.expectRetiredCard(token)
        try await model.openPersonalYear()
        let next = try model.openDefaultHistoryCard(.personal)
        probe.gate.release()
        await first.value
        model.expectIdlePreview()
        #expect(model.cardID == next)
        #expect(model.cardEditor?.isSelected(.title) == false)
    }

    @Test func reactivatingTheSameGroupCannotAdoptThePreviousOpeningOrItsBytes() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        setup.rig.fixture.persistence.flushPendingWritesForTesting()
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let original = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        let movies = setup.movies
        movies.activateGroup(id: "review-b", name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        movies.activateGroup(id: original.report.scope.context.groupId, name: nil, refresh: false)
        setup.users.activate(context: movies.ratingWriteContext)
        setup.users.selectedUser = Club.a
        #expect(first.isCancelled)
        let fresh = setup.owner()
        defer { fresh.close() }
        fresh.start()
        let page = try await fresh.finishedSnapshot()
        #expect(page.report.scope.context != original.report.scope.context)
        let safe = try fresh.openDefaultHistoryCard(.club)
        fresh.requestPreview(cardID: token)
        probe.gate.release()
        await first.value
        await model.task?.value
        #expect(model.visiblePhase == .unavailable)
        model.expectIdlePreview()
        fresh.expectIdlePreview()
        #expect(fresh.cardID == safe)
    }

    @Test func aTitleCorrectionCancelsTheOldDrawingAndRosterChangesInvalidateTheNewOne() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        let index = setup.movies.movies.firstIndex { $0.id == Club.id(13) }
        let position = try #require(index)
        setup.movies.movies[position].title = "Welle"
        #expect(first.isCancelled)
        model.expectRetiredCard(token)
        let revised = try await model.finishedSnapshot()
        model.openCard(generation: model.generation)
        let next = try #require(model.cardID)
        #expect(model.cardEditor?.titleCandidate == "Welle")
        #expect(model.cardEditor?.isSelected(.title) == false)
        model.setCardOption(.title, enabled: true, cardID: next)
        let fresh = try await model.generateTestPreview(cardID: next)
        #expect(fresh.text.hasSuffix("Spitzenfilm · Welle"))
        probe.gate.release()
        await first.value
        #expect(model.cardPreview.result === fresh)
        setup.users.users = [Club.a, Club.c]
        setup.users.users = Club.members
        let restored = try await model.finishedSnapshot()
        #expect(restored.report.libraryRevision == revised.report.libraryRevision)
        model.expectRetiredCard(next)
        model.expectIdlePreview()
    }

    @Test func completionRechecksUnpublishedReadErrorsWithoutAnInterveningViewRead() async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let model = setup.owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        let token = try model.chooseHistoryCardExtras(.club)
        let probe = YearInReviewPreviewProbe()
        defer { probe.gate.release() }
        let first = try await probe.holdFirst(in: model, cardID: token)
        let movies = setup.movies
        let key = movies.groupKey(movies.currentGroupId)
        movies.ratingRestoreErrors[key] = "Unlesbar"
        probe.gate.release()
        await first.value
        movies.ratingRestoreErrors.removeValue(forKey: key)
        model.expectRetiredCard(token)
        model.expectIdlePreview()
    }
}
#endif
