#if DEBUG
import Foundation

extension AppShellUITestFixture {
    var acceptanceEventID: UUID {
        let poll = movieNightStore.pollsByGroup[Self.groupA]?.first { $0.id == AppShellUITestAcceptanceData.datePollID }
        return (try? poll?.finalizationPlan()?.resultEvent.id) ?? AppShellUITestAcceptanceData.eventID
    }

    func acceptanceAuthority() -> MovieNightPlanningAuthority {
        let control = completionControl
        return MovieNightPlanningAuthority(movies: movieStore, users: userStore, nights: movieNightStore,
            authorization: { _ in control.ticket }, verify: { _ in })
    }

    func acceptanceEvent() throws -> MovieNightEvent {
        guard let event = movieNightStore.events(for: Self.groupA).first(where: { $0.id == acceptanceEventID }) else {
            throw MovieNightPlanningError.conflict
        }
        return event
    }

    func prepareAcceptanceTesting() async {
        guard let phase = AppShellUITestConfiguration.acceptancePhase, !acceptancePreparationStarted else { return }
        acceptancePreparationStarted = true
        do {
            #if targetEnvironment(simulator)
            let offlineInvitation = Self.usesOfflineInvitation
            #else
            let offlineInvitation = false
            #endif
            guard ["planning", "film-selection", "started"].contains(phase) || offlineInvitation,
                  preparationError == nil else {
                throw MovieNightPlanningError.invalidContext
            }
            let includesEvent = phase == "film-selection" || phase == "started"
            await movieNightStore.initialLoadTask?.value
            let context = movieStore.ratingWriteContext
            userStore.activate(context: context)
            movieNightStore.activate(context: context)
            let marker = "acceptance-" + phase + "-v1"
            let root = AppShellUITestConfiguration.rootURL
            if try !AppShellUITestSessionSeed.isPrepared(marker, root: root) {
                // An interrupted preparation is preserved and reported. It must
                // never silently overwrite operations accepted before a crash.
                try AppShellUITestSessionSeed.begin(marker, root: root)
                guard movieNightStore.events(for: Self.groupA).isEmpty,
                      movieNightStore.pollsByGroup[Self.groupA]?.isEmpty ?? true else {
                    throw MovieNightPlanningError.conflict
                }
                userStore.selectedUser = Self.members[0]
                try await prepareAcceptanceDatePoll()
                if includesEvent {
                    try await prepareAcceptanceScheduledEvent()
                    try await prepareAcceptanceFilmPoll(applyFilm: phase == "started")
                }
                if phase == "started" { advanceAcceptanceClock() }
                await movieNightStore.flushPendingPersistence()
                movieStore.persistence.flushPendingWritesForTesting()
                let saved = try await movieNightStore.persistence.loadConfirmed()
                guard saved.pollsByGroup[Self.groupA]?.contains(where: { $0.id == AppShellUITestAcceptanceData.datePollID }) == true,
                      saved.eventsByGroup[Self.groupA]?.count ?? 0 == (includesEvent ? 1 : 0) else {
                    throw MovieNightPlanningError.storage
                }
                try AppShellUITestSessionSeed.complete(marker, root: root)
            }
            // Store construction has loaded the actual files on relaunch. No
            // collection or successful workflow state is assigned here.
            #if targetEnvironment(simulator)
            if offlineInvitation { installOfflineInvitationQueue() }
            #endif
            acceptanceState = "ready"
            clubDataReady = true
            isReady = !AppShellUITestConfiguration.holdsReadiness
        } catch {
            acceptanceError = error.localizedDescription
            acceptanceState = "failed"
        }
    }

    func advanceAcceptanceClock() {
        guard let clock = movieNightClock else { return }
        clock.now = clock.start.addingTimeInterval(60)
        AppShellUITestConfiguration.defaults.set(clock.now.timeIntervalSince1970, forKey: "Acceptance_Clock")
        clubHomeModel.refresh()
    }

    func requireAcceptance(_ outcome: MovieNightPollOutcome, operationID: UUID) throws {
        guard outcome == .confirmed(operationID) else {
            throw NSError(domain: "AppShellAcceptance.Poll", code: 1,
                userInfo: [NSLocalizedDescriptionKey: outcome.message])
        }
    }

    func requireAcceptance(_ outcome: MovieNightPlanningOutcome, operationID: UUID) throws {
        guard outcome == .confirmed(operationID) else {
            throw NSError(domain: "AppShellAcceptance.Planning", code: 1,
                userInfo: [NSLocalizedDescriptionKey: outcome.message])
        }
    }
}
#endif
