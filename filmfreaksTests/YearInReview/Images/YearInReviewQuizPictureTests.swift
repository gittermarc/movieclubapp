#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewQuizPictureTests {
    private typealias Request = YearInReviewImageRequest
    private typealias Club = YearInReviewHistory

    @Test func threeDistinctDesignsAreVisibleAndASecondRenderingOfTheSamePosterIsNot() async throws {
        let target = ImageArtworkTestSupport.target
        let first = try await ShellYearPoster.bridge.render(target)
        let second = try await ShellYearPoster.harbor.render(target)
        let third = try await ShellYearPoster.tide.render(target)
        let copy = try await ShellYearPoster.bridge.render(target)
        let distinct = await YearInReviewQuizPictureCheck.canDisplay([first, second, third])
        let repeated = await YearInReviewQuizPictureCheck.canDisplay([first, second, copy])
        #expect(distinct)
        #expect(!repeated)
    }

    @Test func admissionKeepsTheThreePosterLimitAndTheQuizFlag() throws {
        let index = try Club.source().index(calendar: Club.calendar)
        let zone = try #require(TimeZone(secondsFromGMT: 0))
        let moment = YearInReviewMoment(now: Club.now, timeZone: zone, locale: Locale(identifier: "de_DE"))
        let context = YearInReviewImageContext(
            generation: UUID(), scope: index.scope, revision: index.libraryRevision, day: moment.day,
            year: 2026, perspective: .club, memberID: nil, profileActivation: UUID(),
            isolated: DataSafetyRuntime.requiresIsolation
        )
        let requests = try [UInt8(12), 13, 14, 15].map { try Request.poster($0) }
        let scene = YearInReviewImageScene(requests, month: 3, distinguishPosters: true)
        let admitted = scene.admitted(in: index, context: context)
        #expect(scene.requests.count == 3)
        #expect(admitted == scene)
        #expect(admitted.distinguishPosters && admitted.month == 3)
    }

    @Test func samePixelsFromDifferentLocalPathsOnlySuppressPicturesInTheQuiz() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg", "/c.jpg"])
        let requests = try [UInt8(31), 32, 33].map { try Request.poster($0) }
        probe.cached = Set(requests.map(\.filmID))
        let session = probe.makeSession()
        let quiz = probe.show(session, requests, distinguishPosters: true)
        #expect(session.needsDistinctTitleCards(ticket: quiz))
        try await probe.wait(session)
        #expect(session.needsDistinctTitleCards(ticket: quiz))
        #expect(probe.reads.count == 3 && probe.downloads.isEmpty)
        let gallery = probe.show(session, requests)
        #expect(gallery != quiz && !session.needsDistinctTitleCards(ticket: gallery))
        #expect(session.workers.isEmpty && probe.reads.count == 3)
        for request in requests {
            #expect(session.state(for: request, in: .current, ticket: gallery).bitmap != nil)
        }
    }

    @Test func explicitLoadingChecksTheNewImagesAgainstLocalHitsBeforeShowingThem() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg", "/c.jpg"], held: 2)
        defer { probe.gate.release() }
        probe.cached = [Club.id(31)]
        let session = probe.makeSession()
        let requests = try [UInt8(31), 32, 33].map { try Request.poster($0) }
        let ticket = probe.show(session, requests, distinguishPosters: true)
        try await probe.wait(session)
        #expect(!session.needsDistinctTitleCards(ticket: ticket))
        #expect(probe.downloads.isEmpty)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.waitUntilHeld()
        #expect(session.needsDistinctTitleCards(ticket: ticket))
        #expect(session.workers.count == 2)
        probe.gate.release()
        try await probe.wait(session)
        #expect(session.needsDistinctTitleCards(ticket: ticket))
        #expect(!session.canLoadMissingPosters(ticket: ticket))
        #expect(probe.peak == 2 && probe.reads.count == 3 && probe.downloads.count == 2)
    }

    @Test func returningToTheSameQuizRejectsItsOldComparisonAndKeepsBothWorkerSlots() async throws {
        let probe = try await YearInReviewPosterNetworkProbe(["/a.jpg", "/b.jpg", "/c.jpg"])
        let requests = try [UInt8(31), 32, 33].map { try Request.poster($0) }
        probe.cached = Set(requests.map(\.filmID))
        let session = probe.makeSession()
        _ = probe.show(session, requests)
        try await probe.wait(session)
        let notifications = probe.notifications
        // All three bitmaps have already been prepared. Retire only the
        // comparison before its first MainActor turn, with no arbitrary delay.
        let first = probe.show(session, requests, distinguishPosters: true)
        let old = session.workers
        _ = probe.show(session, requests)
        let latest = probe.show(session, requests, distinguishPosters: true)
        #expect(old.count == 1 && old.allSatisfy { $0.isCancelled })
        #expect(first != latest && session.workers.count == 2)
        try await probe.wait(session)
        #expect(!session.needsDistinctTitleCards(ticket: first))
        #expect(session.needsDistinctTitleCards(ticket: latest))
        #expect(probe.notifications == notifications + 1)
        #expect(probe.reads.count == 3)
        probe.valid = false
        #expect(session.needsDistinctTitleCards(ticket: latest))
        #expect(session.ticket == nil)
    }
}
#endif
