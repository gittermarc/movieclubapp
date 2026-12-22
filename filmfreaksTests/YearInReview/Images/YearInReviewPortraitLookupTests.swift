#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewPortraitLookupTests {
    private typealias Probe = YearInReviewPortraitProbe
    private typealias Club = YearInReviewHistory

    private func details(_ movie: Int, id: Int, path: String?) -> TMDbMovieDetails {
        var cast: [TMDbCast] = []
        for number in 1..<7 {
            cast.append(TMDbCast(id: number, name: "Liv", popularity: nil,
                                 character: nil, profile_path: "/wrong.jpg"))
        }
        cast.append(TMDbCast(id: id, name: "Historischer Name", popularity: nil,
                             character: nil, profile_path: path))
        return TMDbMovieDetails(id: movie, title: "Test", vote_average: 0,
                                credits: TMDbCredits(cast: cast, crew: []))
    }

    @Test func aLaterLocalHitWinsOverAnUncachedPathWithinThreeOwnedFilms() async throws {
        let local = YearInReviewImageFixture()
        defer { local.dispose() }
        await local.store(details(11, id: 602, path: "/wrong.jpg"), key: 11)
        await local.store(details(13, id: 601, path: "/absent.jpg"), key: 13)
        await local.store(details(14, id: 601, path: "/cached.jpg"), key: 14)
        let url = try #require(MovieMetadataPresentation.imageURL(path: "/cached.jpg", width: .w185))
        try await local.seed(url)
        let probe = try await Probe()
        let session = probe.makeSession(local: local.client)
        let face = try probe.face(601, more: [13, 14, 12])
        let ticket = probe.show(session, [face, face])
        try await probe.wait(session)
        #expect(probe.reads == [Club.id(11), Club.id(13), Club.id(14)])
        #expect(session.state(for: face, in: .current, ticket: ticket).bitmap != nil)
        #expect(!session.canLoadMissingPosters(ticket: ticket))
        #expect(probe.people.isEmpty && probe.images.isEmpty)
        #expect(await local.loads == 0)
    }

    @Test func directorNeedsOwnDirectorFilmsAndAnExactCachedCastIDToSkipDetails() async throws {
        let local = YearInReviewImageFixture()
        defer { local.dispose() }
        await local.store(details(12, id: 701, path: "/ada.jpg"), key: 12)
        let probe = try await Probe()
        let session = probe.makeSession(local: local.client)
        let face = try probe.face(701, role: .directors, film: 12, more: [14])
        let ticket = probe.show(session, [face])
        try await probe.wait(session)
        #expect(probe.people.isEmpty && probe.images.isEmpty)
        #expect(session.missingPersonIDs(ticket: ticket).isEmpty)
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people.isEmpty && probe.images.map(\.path) == ["/t/p/w500/ada.jpg"])
        #expect(probe.targets == [face.spec.target])
        #expect(session.state(for: face, in: .current, ticket: ticket).bitmap != nil)
        #expect(await local.loads == 0)
    }

    @Test func wrongMovieWrongPersonAndUnsafePathAllRequireConsentForTheRealID() async throws {
        let local = YearInReviewImageFixture()
        defer { local.dispose() }
        await local.store(details(18, id: 601, path: "/wrong.jpg"), key: 11)
        await local.store(details(12, id: 602, path: "/wrong.jpg"), key: 12)
        await local.store(details(13, id: 601, path: "/wrong.jpg?other=1"), key: 13)
        let bad = try #require(MovieMetadataPresentation.imageURL(path: "/wrong.jpg", width: .w500))
        try await local.seed(bad)
        let probe = try await Probe()
        let session = probe.makeSession(local: local.client)
        let face = try probe.face(601, more: [12, 13])
        let ticket = probe.show(session, [face])
        try await probe.wait(session)
        #expect(probe.reads.count == 3 && probe.people.isEmpty && probe.images.isEmpty)
        #expect(session.state(for: face, in: .current, ticket: ticket).bitmap == nil)
        #expect(session.missingPersonIDs(ticket: ticket) == [601])
        #expect(session.loadMissingPosters(ticket: ticket))
        try await probe.wait(session)
        #expect(probe.people == [601] && probe.images.map(\.lastPathComponent) == ["p601.jpg"])
        #expect(await local.loads == 0)
    }

    @Test func aForeignRoleYearOrContributionCannotAuthorizeEvenALocalProbe() async throws {
        let probe = try await Probe()
        let session = probe.makeSession()
        let invalid = try [probe.face(701), probe.face(602, role: .directors),
                           probe.face(601, more: [15]), probe.face(602, more: [21])]
        let ticket = probe.show(session, invalid)
        try await probe.wait(session)
        for request in invalid {
            #expect(session.state(for: request, in: .current, ticket: ticket).isHidden)
        }
        #expect(!session.loadMissingPosters(ticket: ticket))
        #expect(probe.reads.isEmpty && probe.people.isEmpty && probe.images.isEmpty)
        let legacy = try probe.face(601, role: nil)
        let local = probe.show(session, [legacy])
        try await probe.wait(session)
        #expect(probe.reads == [Club.id(11)])
        #expect(!session.canLoadMissingPosters(ticket: local))
    }

    @Test func liveDetailsRemainDisabledEvenOnAnExplicitRequestInIsolation() async throws {
        try #require(DataSafetyRuntime.requiresIsolation)
        do {
            _ = try await YearInReviewImageClient.production.profilePath(for: 601)
            Issue.record("Eine isolierte Öffnung darf keinen produktiven Personenabruf starten.")
        } catch DataSafetyIsolationError.liveServiceDisabled {
            #expect(!DataSafetyRuntime.allowsLiveServices)
        }
    }
}
#endif
