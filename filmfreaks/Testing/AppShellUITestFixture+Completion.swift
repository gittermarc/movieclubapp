#if DEBUG
import Foundation

extension AppShellUITestFixture {
    static let completionAlternativeID = UUID(uuidString: "99900000-0000-4000-8000-000000000005")!

    func makeCompletionCoordinator() -> MovieNightCompletionCoordinator {
        let clock = movieNightClock
        let control = completionControl
        return MovieNightCompletionCoordinator(movieStore: movieStore, userStore: userStore,
            movieNightStore: movieNightStore,
            journal: MovieNightCompletionWorkflowJournal(rootURL: AppShellUITestConfiguration.rootURL),
            handoffs: pushInbox.handoffs, authorization: { _ in control.ticket }, verifyWriteAccess: { _ in },
            now: { clock?.now ?? AppShellUITestClubData.now }, didReach: { [weak self] boundary in
                guard let self else { throw CancellationError() }
                if let groupID = self.movieStore.ratingWriteContext.groupId {
                    let eventID = AppShellUITestConfiguration.usesAcceptanceData
                        ? self.acceptanceEventID : AppShellUITestClubData.nextNightID
                    let key = MovieNightCompletion.storageKey(eventID: eventID, groupID: groupID)
                    let intent = try self.movieNightCompletion.journal.entries()[key]
                    control.record(intent?.id)
                }
                try await control.reached(boundary)
            })
    }

    func prepareCompletionTesting() async {
        guard AppShellUITestCompletionControl.isEnabled else { return }
        let marker = "CompletionFixture_Seeded"
        let defaults = AppShellUITestConfiguration.defaults
        guard !defaults.bool(forKey: marker) else { return }
        let context = movieStore.ratingWriteContext
        userStore.activate(context: context)
        movieNightStore.activate(context: context)
        if !movieStore.backlogMovies.contains(where: { $0.id == Self.completionAlternativeID }) {
            var alternative = Movie(id: Self.completionAlternativeID, title: "Abweichender Backlogfilm", year: "2024")
            alternative.groupId = context.groupId
            movieStore.backlogMovies.append(alternative)
        }
        if AppShellUITestConfiguration.clubScenario == "night-completion-missing" {
            movieStore.backlogMovies = []
        }
        if AppShellUITestConfiguration.clubScenario == "night-completion-old", let clock = movieNightClock {
            for groupID in [Self.groupA, Self.groupB] {
                movieNightStore.eventsByGroup[groupID] = movieNightStore.events(for: groupID).map { event in
                    guard event.id == AppShellUITestClubData.nextNightID else { return event }
                    var old = event
                    old.proposedStart = clock.start.addingTimeInterval(-45 * 86_400)
                    return old
                }
            }
        }
        movieNightStore.persist()
        await movieNightStore.flushPendingPersistence()
        movieStore.persistence.flushPendingWritesForTesting()
        do {
            _ = try await movieNightStore.persistence.loadConfirmed()
            _ = try movieStore.persistence.loadBacklogMoviesStrict(groupId: context.groupId)
            defaults.set(true, forKey: marker)
        } catch { continuationPreparationError = error.localizedDescription }
    }
}
#endif
