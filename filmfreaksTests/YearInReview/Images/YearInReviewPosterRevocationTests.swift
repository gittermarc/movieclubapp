#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPosterRevocationTests {
    private typealias Request = YearInReviewImageRequest

    @Test(arguments: [false, true])
    func returningToSamePageRejectsRetiredResultsAndStopsPendingDownloads(fail: Bool) async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg", "/c.jpg", "/d.jpg"], held: 2)
        defer { probe.gate.release() }
        if fail { probe.failing = ["a.jpg", "b.jpg"] }
        let session = probe.makeSession()
        let a = try Request.poster(31)
        let b = try Request.poster(32)
        let c = try Request.poster(33)
        let d = try Request.poster(34)
        let first = probe.show(session, [a, b, c])
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: first))
        try await probe.waitUntilHeld()
        let cancelled = session.workers
        let second = probe.show(session, [d], next: [a, b, c])
        let returned = probe.show(session, [a, b, c], next: [d])
        #expect(first != returned)
        #expect(!session.loadMissingPosters(ticket: first))
        #expect(!session.loadMissingPosters(ticket: second))
        #expect(cancelled.count == 2)
        #expect(cancelled.allSatisfy { $0.isCancelled })
        #expect(session.workers.count == 2)
        #expect(!session.isLoadingMissingPosters)
        #expect(probe.reads.count == 3)
        probe.gate.release()
        try await probe.wait(session)
        #expect(probe.peak == 2)
        #expect(probe.downloads.count == 2)
        #expect(probe.reads.count == 4)
        #expect(!session.missingPosterLoadFailed)
        #expect(session.canLoadMissingPosters(ticket: returned))
        for request in [a, b, c] {
            #expect(session.state(for: request, in: .current, ticket: returned).bitmap == nil)
        }
        probe.failing.removeAll()
        #expect(session.loadMissingPosters(ticket: returned))
        try await probe.wait(session)
        #expect(probe.downloads.count == 5)
        #expect(session.state(for: d, in: .next, ticket: returned).bitmap == nil)
    }

    @Test func revokedTapRetiresTheOldTicketEvenAfterRestoringTheScope() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg"])
        let session = probe.makeSession()
        let ticket = probe.show(session, [try Request.poster(31)])
        try await probe.wait(session)
        probe.valid = false
        #expect(!session.loadMissingPosters(ticket: ticket))
        probe.valid = true
        #expect(!session.loadMissingPosters(ticket: ticket))
        #expect(probe.downloads.isEmpty)
    }

    @Test func revocationStopsAnActiveBatchAndNeverPublishesItsError() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg", "/c.jpg"], held: 2)
        defer { probe.gate.release() }
        probe.failing = ["a.jpg"]
        let session = probe.makeSession()
        let requests = try (31..<34).map { try Request.poster(UInt8($0)) }
        let ticket = probe.show(session, requests)
        try await probe.wait(session)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.waitUntilHeld()
        let count = probe.notifications
        probe.valid = false
        probe.gate.release()
        try await probe.wait(session)
        #expect(session.ticket == nil)
        #expect(!session.isLoadingMissingPosters)
        #expect(!session.missingPosterLoadFailed)
        #expect(probe.notifications == count)
        #expect(probe.downloads.count == 2)
        #expect(session.state(for: requests[0], in: .current, ticket: ticket).isHidden)
    }
}
#endif
