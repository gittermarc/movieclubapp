#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Real, bound Home projection plus the same isolated stores used by the statistics window.
@MainActor
final class YearInReviewEntryFixture {
    typealias Club = YearInReviewHistory
    let stores: ClubHomeFocusStoreFixture
    let shell = AppShellState()
    let coordinator = AppRatingHandoffCoordinator()
    let editorID = Club.id(122)
    private(set) var dismissals = 0
    private(set) var sheetOperation: (@MainActor () -> Void)?
    private var checkpoint: CheckedContinuation<Bool, Never>?

    init() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        stores = try ClubHomeFocusStoreFixture()
        stores.clock.now = Club.now
        stores.clock.calendar.locale = Locale(identifier: "de_DE")
        stores.clock.calendar.timeZone = stores.clock.timeZone
        stores.users.activate(context: stores.movies.ratingWriteContext)
        stores.users.users = Club.members
        stores.users.selectedUser = Club.a
        let group = stores.movies.currentGroupId
        let earlier = Club.film(40, "Archiv", Club.instant("2024-06-08T12:00:00Z"),
                                [Club.row(90, Club.a, 9)])
        stores.movies.movies = (Club.watched + [earlier]).map { film in
            var value = film
            value.groupId = group
            return value
        }
        shell.activate(context: stores.movies.ratingWriteContext)
    }

    var clock: YearInReviewClock {
        YearInReviewClock { [stores] in
            YearInReviewMoment(now: stores.clock.now, timeZone: stores.clock.timeZone,
                               locale: Locale(identifier: "de_DE"))
        }
    }

    func request() throws -> ClubHomeActionRequest {
        let snapshot = try #require(stores.home.snapshot)
        let available = snapshot.sourceState.canOpenYearInReview(in: snapshot.context)
        try #require(available)
        return ClubHomeActionRequest(context: snapshot.context, action: .yearInReview)
    }

    func submit(_ request: ClubHomeActionRequest, holdSheet: Bool = false) {
        let entry = YearInReviewClubHandoff(navigation: shell, home: stores.home, movies: stores.movies)
        entry.start(request, using: coordinator) { [weak self] operation in
            if holdSheet {
                self?.sheetOperation = operation
            } else {
                operation()
            }
        }
    }

    func mountEditor() throws {
        let registered = coordinator.register(id: editorID, close: { [weak self] in
            guard let self else { return false }
            return await withCheckedContinuation { self.checkpoint = $0 }
        }, dismiss: { [weak self] in self?.dismissals += 1 })
        try #require(registered)
    }

    func waitForCheckpoint() async throws {
        try await dataSafetyEventually("Die Entwurfssicherung muss begonnen haben.") { self.checkpoint != nil }
    }

    func finishCheckpoint(_ saved: Bool) {
        let pending = checkpoint
        checkpoint = nil
        pending?.resume(returning: saved)
    }

    func dismissSheet() {
        let open = sheetOperation
        sheetOperation = nil
        open?()
    }

    func cleanup() {
        coordinator.cancelPending()
        finishCheckpoint(false)
        sheetOperation = nil
        shell.endYearInReview()
        stores.cleanup()
    }
}
#endif
