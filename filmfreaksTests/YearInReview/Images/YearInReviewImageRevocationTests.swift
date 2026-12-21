#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewImageRevocationTests {
    private typealias Club = YearInReviewHistory
    private typealias Request = YearInReviewImageRequest

    @Test func aShortReadFailureWithoutAnyCardRetiresTheConsumerAndItsAction() async throws {
        enum Failure { case cache, journal, alignment }
        for failure in [Failure.cache, .journal, .alignment] {
            try await checkRetirement { setup, model in
                let original = model.generation
                let movies = setup.movies
                let key = movies.groupKey(movies.currentGroupId)
                switch failure {
                case .cache: movies.cacheLoadErrors[key] = "Unlesbar"
                case .journal: movies.ratingRestoreErrors[key] = "Unlesbar"
                case .alignment: setup.users.activeRefreshContext = nil
                }
                // Restore synchronously without reading the model during the interruption.
                movies.cacheLoadErrors.removeValue(forKey: key)
                movies.ratingRestoreErrors.removeValue(forKey: key)
                setup.users.activeRefreshContext = movies.ratingWriteContext
                #expect(model.generation == original)
                #expect(model.snapshot != nil)
            }
        }
    }

    @Test func repairRosterAndBothListsRevokeAllInFlightImages() async throws {
        enum Change { case repair, roster, watched, backlog }
        for change in [Change.repair, .roster, .watched, .backlog] {
            try await checkRetirement { setup, model in
                let revision = setup.movies.libraryRevision
                switch change {
                case .repair:
                    setup.movies.isRepairingMovieCache = true
                    setup.movies.isRepairingMovieCache = false
                case .roster:
                    setup.users.users = [Club.a, Club.b]
                    setup.users.users = Club.members
                    #expect(setup.movies.libraryRevision == revision)
                case .watched:
                    let movies = setup.movies.movies
                    setup.movies.movies = []
                    setup.movies.movies = movies
                case .backlog:
                    setup.movies.backlogMovies = Array(setup.movies.movies.prefix(1))
                    setup.movies.backlogMovies = []
                }
                #expect(model.imageAccess == nil)
            }
        }
    }

    @Test func profileAndGroupRoundTripsDoNotReviveHeldImages() async throws {
        try await checkRetirement(personal: true) { setup, model in
            setup.users.selectedUser = Club.b
            setup.users.selectedUser = Club.a
            #expect(model.perspective == .club)
        }
        try await checkRetirement { setup, _ in
            let original = setup.movies.ratingWriteContext
            let members = setup.users.groupActivationID
            setup.rig.fixture.persistence.flushPendingWritesForTesting()
            setup.movies.activateGroup(id: "review-b", name: nil, refresh: false)
            setup.users.activate(context: setup.movies.ratingWriteContext)
            setup.movies.activateGroup(id: original.groupId, name: nil, refresh: false)
            setup.users.activate(context: setup.movies.ratingWriteContext)
            #expect(setup.movies.ratingWriteContext != original)
            #expect(setup.users.groupActivationID != members)
        }
        try await checkRetirement { setup, _ in
            let members = setup.users.groupActivationID
            setup.users.currentGroupId = "review-b"
            setup.users.currentGroupId = setup.movies.currentGroupId
            #expect(setup.users.groupActivationID != members)
        }
    }

    @Test(arguments: [false, true])
    func alreadyReadyPixelsDisappearOnTheFirstInvalidReadEvenWithoutShellEvent(zone: Bool) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        let probe = try await YearInReviewImageProbe()
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        let request = try Request.poster(11)
        let ticket = try model.startImages([request])
        try await model.waitForImages()
        #expect(model.imageState(for: request, ticket: ticket).bitmap != nil)
        let originalTime = setup.now
        let originalZone = setup.zone
        if zone {
            setup.zone = try #require(TimeZone(identifier: "Europe/Berlin"))
        } else {
            setup.now = Club.instant("2026-10-01T00:00:00Z")
        }
        #expect(model.imageState(for: request, ticket: ticket).isHidden)
        setup.now = originalTime
        setup.zone = originalZone
        #expect(model.imageState(for: request, ticket: ticket).isHidden)
    }

    private func checkRetirement(
        personal: Bool = false, change: @MainActor (YearInReviewModelSetup, YearInReviewModel) throws -> Void
    ) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = Club.a
        let probe = try await YearInReviewImageProbe(held: 1)
        defer { probe.gate.release() }
        let opening = try await setup.openImages(probe.client)
        defer { opening.close() }
        let model = try #require(opening.model)
        if personal { try await model.openPersonalYear() }
        let request = try Request.poster(11)
        let ticket = try model.startImages([request])
        try await probe.waitUntilHeld()
        let control = try #require(model.imageAccess)
        let old = try #require(model.imageWorkersForTesting.first)
        #expect(model.cardID == nil)
        try change(setup, model)
        #expect(old.isCancelled)
        #expect(model.imageState(for: request, ticket: ticket).isHidden)
        await model.task?.value
        let plan = YearInReviewImagePlan(current: .init([request]))
        #expect(model.prepareImages(plan, access: control) == nil)
        probe.gate.release()
        await old.value
        #expect(probe.requests.count == 1)
        #expect(model.imageState(for: request, ticket: ticket).isHidden)
    }
}
#endif
