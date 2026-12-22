#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPortraitLifetimeTests {
    private typealias Probe = YearInReviewPortraitProbe

    @Test(arguments: [false, true])
    func aLateResponseOrErrorCannotSurviveAReturnToTheSameRole(fail: Bool) async throws {
        let probe = try await Probe(held: 2)
        defer { probe.gate.release() }
        probe.failDetails = fail
        let session = probe.makeSession()
        let people = try [probe.face(601), probe.face(602), probe.face(603)]
        let first = probe.show(session, people)
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: first))
        try await probe.waitUntilHeld()
        session.invalidate()
        let other = try probe.face(701, role: .directors)
        let middle = probe.show(session, [other])
        let last = probe.show(session, people)
        #expect(first != last && middle != last)
        #expect(session.workers.count == 2 && session.workers.allSatisfy { $0.isCancelled })
        #expect(!session.loadMissingPosters(ticket: first))
        #expect(!session.loadMissingPosters(ticket: middle))
        probe.gate.release()
        try await probe.wait(session)
        #expect(probe.peak == 2 && probe.people.count == 2 && probe.images.isEmpty)
        #expect(!session.missingPosterLoadFailed)
        #expect(session.missingPersonIDs(ticket: last) == [601, 602, 603])
        for request in people {
            #expect(session.state(for: request, in: .current, ticket: first).isHidden)
            #expect(session.state(for: request, in: .current, ticket: last).bitmap == nil)
        }
    }

    @Test func losingReadAccessAfterPersonLookupPreventsTheImageRequest() async throws {
        let probe = try await Probe(held: 1)
        defer { probe.gate.release() }
        let session = probe.makeSession()
        let face = try probe.face(601)
        let ticket = probe.show(session, [face])
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.waitUntilHeld()
        probe.valid = false
        probe.gate.release()
        try await probe.wait(session)
        probe.valid = true
        #expect(session.ticket == nil && !session.missingPosterLoadFailed)
        #expect(probe.people == [601] && probe.images.isEmpty)
        #expect(!session.loadMissingPosters(ticket: ticket))
        #expect(session.state(for: face, in: .current, ticket: ticket).isHidden)
    }

    @Test func overlappingTapsDoNotRunTheSamePersonTwiceWhileCancellationDrains() async throws {
        let probe = try await Probe(held: 1)
        defer { probe.gate.release() }
        let session = probe.makeSession()
        let face = try probe.face(601)
        let first = probe.show(session, [face])
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: first))
        try await probe.waitUntilHeld()
        session.retireCreditPage()
        let second = probe.show(session, [face])
        try await dataSafetyEventually("Die lokale Probe der neuen Ansicht ist abgeschlossen.") {
            session.canLoadMissingPosters(ticket: second)
        }
        #expect(session.loadMissingPosters(ticket: second))
        #expect(session.workers.count == 1 && session.workers.first?.isCancelled == true)
        #expect(session.isLoadingMissingPosters && !session.loadMissingPosters(ticket: second))
        probe.gate.release()
        try await probe.wait(session)
        #expect(probe.peak == 1 && probe.people == [601, 601])
        #expect(probe.images.count == 1 && !session.missingPosterLoadFailed)
        #expect(session.state(for: face, in: .current, ticket: first).isHidden)
        #expect(session.state(for: face, in: .current, ticket: second).bitmap != nil)
    }

    @Test func onlyPreparedPhotosWithTheExactSameRoleEvidenceAndSizeCanMoveToTheNextPage() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let a = try probe.face(601)
        let b = try probe.face(602)
        let c = try probe.face(603)
        let ticket = probe.show(session, [a, b, c])
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        session.retireCreditPage()
        #expect(session.ticket == nil && !session.loadMissingPosters(ticket: ticket))
        let changedFilm = try probe.face(602, film: 12)
        let changedSize = try probe.face(603, size: 38)
        let next = probe.show(session, [changedFilm, a, changedSize])
        try await probe.wait(session)
        #expect(session.state(for: a, in: .current, ticket: next).bitmap != nil)
        #expect(session.missingPersonIDs(ticket: next) == [602, 603])
        #expect(probe.reads.count == 5 && probe.people.count == 3)
        session.retireCreditPage()
        let director = try probe.face(601, role: .directors)
        let switched = probe.show(session, [director])
        try await probe.wait(session)
        #expect(session.state(for: director, in: .current, ticket: switched).bitmap == nil)
        #expect(session.missingPersonIDs(ticket: switched) == [601])
        #expect(probe.images.count == 3)
    }

    @Test func aNewProfileActivationCannotReusePreparedPhotosEvenForTheSameMember() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let face = try probe.face(601)
        let first = probe.show(session, [face])
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: first))
        try await probe.wait(session)
        session.retireCreditPage()
        let original = probe.context
        let newer = YearInReviewImageContext(
            generation: original.generation, scope: original.scope, revision: original.revision, day: original.day,
            year: original.year, perspective: original.perspective, memberID: original.memberID,
            profileActivation: UUID(), isolated: original.isolated
        )
        let next = probe.show(session, [face], context: newer)
        try await probe.wait(session)
        #expect(probe.reads.count == 2 && probe.people == [601])
        #expect(session.state(for: face, in: .current, ticket: next).bitmap == nil)
        #expect(session.missingPersonIDs(ticket: next) == [601])
    }
}
#endif
