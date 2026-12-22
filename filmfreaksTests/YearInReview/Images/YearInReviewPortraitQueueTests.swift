#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPortraitQueueTests {
    private typealias Probe = YearInReviewPortraitProbe
    private typealias Request = YearInReviewImageRequest

    @Test func aPosterAndAPersonShareBothSlotsAndOnlyOneTap() async throws {
        let probe = try await Probe(held: 2)
        defer { probe.gate.release() }
        let session = probe.makeSession()
        let current = try [Request.poster(11), probe.face(601), probe.face(602), probe.face(603)]
        let next = try probe.face(604)
        let ticket = probe.show(session, current, next: [next])
        try await probe.wait(session)
        #expect(probe.images.isEmpty && probe.people.isEmpty)
        #expect(session.missingPersonIDs(ticket: ticket) == [601, 602, 603])
        #expect(!session.loadMissingPosters(ticket: UUID()))
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.waitUntilHeld()
        #expect(probe.images.count == 1 && probe.people == [601])
        #expect(!session.loadMissingPosters(ticket: ticket))
        #expect(session.isLoadingMissingPosters)
        probe.gate.release()
        try await probe.wait(session)
        #expect(probe.peak == 2 && probe.people.count == 3)
        #expect(Set(probe.people) == [601, 602, 603])
        #expect(Set(probe.images.map(\.lastPathComponent)) == ["cover-11.jpg", "p601.jpg", "p602.jpg", "p603.jpg"])
        #expect(probe.images.count == 4 && !session.canLoadMissingPosters(ticket: ticket))
        for request in current {
            #expect(session.state(for: request, in: .current, ticket: ticket).bitmap != nil)
        }
        #expect(session.state(for: next, in: .next, ticket: ticket).bitmap == nil)
    }

    @Test func sameIDUsesOneLookupAndTheLargestTargetAndTheFourthIsNeverOffered() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let small = try probe.face(601, size: 40)
        let large = try probe.face(601)
        let fourth = try probe.face(604)
        let rows = try [small, small, large, probe.face(602), probe.face(603), fourth]
        let ticket = probe.show(session, rows)
        try await probe.wait(session)
        #expect(session.missingPersonIDs(ticket: ticket) == [601, 602, 603])
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people.count == 3 && Set(probe.people) == [601, 602, 603])
        #expect(probe.images.count == 3 && probe.targets.allSatisfy { $0 == large.spec.target })
        #expect(!session.canLoadMissingPosters(ticket: ticket))
        for request in [small, large] {
            #expect(session.state(for: request, in: .current, ticket: ticket).bitmap != nil)
        }
        #expect(session.state(for: fourth, in: .current, ticket: ticket).bitmap == nil)
    }

    @Test func badIdentityOrMissingProfileCannotDownloadAndRetryRequiresANewTap() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let requests = try [probe.face(601), probe.face(602), probe.face(603)]
        probe.special = [601: .init(id: nil, path: "/missing.jpg"),
                         602: .init(id: 601, path: "/foreign.jpg"),
                         603: .init(id: 603, path: nil)]
        let ticket = probe.show(session, requests)
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people.count == 3 && probe.images.isEmpty)
        #expect(session.missingPosterLoadFailed)
        #expect(probe.show(session, requests) == ticket)
        #expect(session.missingPersonIDs(ticket: ticket) == [601, 602, 603])
        #expect(session.workers.isEmpty && probe.people.count == 3)
        probe.special = [601: .init(id: 601, path: "/unsafe.jpg?x=1")]
        probe.failures = ["p603.jpg"]
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people.count == 6 && probe.images.count == 2)
        #expect(session.missingPersonIDs(ticket: ticket) == [601])
        #expect(session.missingPosterLoadFailed)
        probe.special.removeAll()
        probe.failures.removeAll()
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people.count == 7 && probe.people.last == 601)
        #expect(probe.images.count == 4 && !session.missingPosterLoadFailed)
        #expect(!session.canLoadMissingPosters(ticket: ticket))
    }

    @Test func mixedRolesCannotOfferAnyPersonLookup() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let rows = try [probe.face(601), probe.face(701, role: .directors)]
        let ticket = probe.show(session, rows)
        try await probe.wait(session)
        #expect(!session.canLoadMissingPosters(ticket: ticket))
        #expect(probe.people.isEmpty && probe.images.isEmpty)
    }
}
#endif
