#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPosterBatchTests {
    private typealias Request = YearInReviewImageRequest

    @Test func oneTapLoadsAtMostFiveCurrentPostersWithTwoSharedSlots() async throws {
        let paths = (31..<38).map { "/\($0).jpg" }
        let probe = try await YearInReviewPosterNetworkProbe(paths, held: 2)
        defer { probe.gate.release() }
        let session = probe.makeSession()
        let current = try (31..<37).map { try Request.poster(UInt8($0)) }
        let next = try Request.poster(37)
        let ticket = probe.show(session, current, next: [next])
        #expect(!session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.reads.count == 7)
        #expect(probe.downloads.isEmpty)
        #expect(session.canLoadMissingPosters(ticket: ticket))
        #expect(!session.loadMissingPosters(ticket: UUID()))
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.waitUntilHeld()
        #expect(session.isLoadingMissingPosters)
        #expect(!session.loadMissingPosters(ticket: ticket))
        #expect(probe.downloads.count == 2)
        probe.gate.release()
        try await probe.wait(session)
        #expect(!session.isLoadingMissingPosters)
        #expect(!session.missingPosterLoadFailed)
        #expect(probe.downloads.count == 5)
        #expect(Set(probe.downloads.map(\.lastPathComponent)) == ["31.jpg", "32.jpg", "33.jpg", "34.jpg", "35.jpg"])
        #expect(probe.peak == 2)
        #expect(session.ticket == ticket)
        for request in current.prefix(5) {
            #expect(session.state(for: request, in: .current, ticket: ticket).bitmap != nil)
        }
        #expect(session.state(for: current[5], in: .current, ticket: ticket).bitmap == nil)
        #expect(session.state(for: next, in: .next, ticket: ticket).bitmap == nil)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.downloads.count == 6)
        #expect(probe.downloads.last?.lastPathComponent == "36.jpg")
        #expect(!session.canLoadMissingPosters(ticket: ticket))
    }

    @Test func oneRequestSharesAValidatedPathAndSkipsCacheHitsAndUnknownKeys() async throws {
        let probe = try await YearInReviewPosterNetworkProbe([
            "/same.jpg", " same.jpg ", "/cached.jpg", nil, "https://example.invalid/x.jpg", "/a%2Fb.jpg"
        ])
        let session = probe.makeSession()
        let current = try (31..<37).map { try Request.poster(UInt8($0)) }
        probe.cached = [current[2].filmID]
        let ticket = probe.show(session, current)
        try await probe.wait(session)
        #expect(probe.downloads.isEmpty)
        #expect(session.state(for: current[2], in: .current, ticket: ticket).bitmap != nil)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        let url = try #require(MovieMetadataPresentation.posterURL(path: "/same.jpg", width: .w92))
        #expect(probe.downloads == [url])
        for request in current.prefix(3) {
            #expect(session.state(for: request, in: .current, ticket: ticket).bitmap != nil)
        }
        #expect(!session.canLoadMissingPosters(ticket: ticket))
        #expect(!session.loadMissingPosters(ticket: ticket))
    }

    @Test func retryNeedsAnotherTapAndOnlyRepeatsTheFailedPoster() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg"])
        probe.failing = ["b.jpg"]
        let session = probe.makeSession()
        let a = try Request.poster(31)
        let b = try Request.poster(32)
        let ticket = probe.show(session, [a, b])
        try await probe.wait(session)
        let before = probe.notifications
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.notifications > before)
        #expect(session.missingPosterLoadFailed)
        #expect(probe.downloads.count == 2)
        #expect(session.state(for: a, in: .current, ticket: ticket).bitmap != nil)
        #expect(session.state(for: b, in: .current, ticket: ticket).bitmap == nil)
        #expect(session.canLoadMissingPosters(ticket: ticket))
        probe.failing.removeAll()
        #expect(session.loadMissingPosters(ticket: ticket))
        #expect(!session.missingPosterLoadFailed)
        try await probe.wait(session)
        #expect(probe.downloads.count == 3)
        #expect(probe.downloads.last?.lastPathComponent == "b.jpg")
        #expect(session.state(for: b, in: .current, ticket: ticket).bitmap != nil)
        #expect(!session.canLoadMissingPosters(ticket: ticket))
    }
}
#endif
