#if DEBUG
import Foundation

extension AppShellUITestFixture {
    func refreshForTesting() async {
        let context = movieStore.ratingWriteContext
        let observe = AppShellUITestConfiguration.appRefreshScenario != nil
        if observe {
            print("TMC-PR02-FIX08 Pull beginnt · abgeschlossen=\(completedPullRefreshCount)")
        }
        let result = await requestRefresh(.pullToRefresh, context: context)
        completedPullRefreshCount += 1
        if observe {
            print("TMC-PR02-FIX08 Pull zurück · abgeschlossen=\(completedPullRefreshCount) "
                + "aktiv=\(activeMovieReadCount) erfolgreich=\(result.isSuccessful) "
                + "überholt=\(result.status == .superseded) abgebrochen=\(Task.isCancelled)")
        }
    }

    func openFixtureActivity() {
        guard AppShellUITestConfiguration.usesClubHomeData,
              let context = clubHomeModel.snapshot?.context ?? clubHomeModel.inputProvider?().context else {
            shellState.request(.activity)
            return
        }
        shellState.request(.club(ClubHomeActionRequest(context: context, action: .activity)))
    }

    func prepareClubData() async {
        guard AppShellUITestConfiguration.usesClubHomeData, !clubDataReady else { return }
        await movieNightStore.initialLoadTask?.value
        userStore.activate(context: movieStore.ratingWriteContext)
        movieNightStore.activate(context: movieStore.ratingWriteContext)
        let recommendations = AppShellUITestConfiguration.usesNightRecommendations
        if recommendations {
            movieNightClock?.now = AppShellUITestClubData.now
            userStore.selectedUser = Self.members[0]
        }
        let alreadySeeded = AppShellUITestConfiguration.defaults.bool(forKey: "PlanningRevision_ClubSeeded")
        for groupID in [Self.groupA, Self.groupB] where !alreadySeeded {
            if recommendations {
                prepareRecommendationNight(groupID: groupID)
            } else {
                let events = AppShellUITestClubData.events(groupID: groupID)
                movieNightStore.eventsByGroup[groupID] = movieNightClock?.events(from: events) ?? events
                movieNightStore.responsesByGroup[groupID] = AppShellUITestClubData.responses()
                movieNightStore.activityByGroup[groupID] = AppShellUITestClubData.activities(groupID: groupID)
            }
            goalsStore.persistYearlyGoals(AppShellUITestClubVisualData.goals, groupId: groupID)
        }
        goalsStore.activate(context: movieStore.ratingWriteContext)
        if !alreadySeeded {
            goalsStore.applyRemoteYearly(AppShellUITestClubVisualData.goals, groupId: movieStore.currentGroupId)
        }
        prepareClubPresentation()
        switch AppShellUITestConfiguration.clubScenario {
        case "no-profile": userStore.selectedUser = nil
        case "hide-years": displaySettings.showMovieYearInLists = false
        case "empty-members":
            if !alreadySeeded { userStore.users = [] }
            userStore.selectedUser = nil
        case "no-night": if !alreadySeeded { clearClubNights() }
        case "empty-movies": if !alreadySeeded { movieStore.movies = [] }
        case "no-ratings":
            if !alreadySeeded {
                movieStore.movies = movieStore.movies.map { movie in
                    var movie = movie
                    movie.ratings = []
                    return movie
                }
            }
        case "error", "ratings-current-error":
            movieStore.lastCloudSyncError = "Isolierter Club-Test: Aktualisierung fehlgeschlagen."
        case "loading":
            movieNightStore.isLoaded = false
            movieStore.movies = []
        case "refreshing": movieNightStore.isLoaded = false
        case "unavailable":
            movieStore.cacheLoadErrors[movieStore.groupKey(movieStore.currentGroupId)] = "Isolierter Lesefehler."
            movieStore.movieCacheRecoveryState = .failed("Die lokale Testsammlung ist nicht verfügbar.")
        case "members-unavailable": userStore.currentGroupId = "shell-ui-other-members"
        default: break
        }
        await prepareCompletionTesting()
        await preparePlanningRevisionTesting()
        clubDataReady = true
        isReady = !AppShellUITestConfiguration.holdsReadiness
    }

    func clearClubNights() {
        guard let groupID = movieStore.currentGroupId else { return }
        movieNightStore.eventsByGroup[groupID] = []
        movieNightStore.responsesByGroup[groupID] = []
    }

    func captureClubRating() {
        guard let context = clubHomeModel.snapshot?.context ?? clubHomeModel.inputProvider?().context else { return }
        capturedClubAction = ClubHomeActionRequest(context: context, action: .ownRating(movieID: Self.movieID))
    }

    func captureClubNight() {
        guard let context = clubHomeModel.snapshot?.context ?? clubHomeModel.inputProvider?().context else { return }
        capturedClubAction = ClubHomeActionRequest(context: context,
            action: .movieNight(eventID: AppShellUITestClubData.nextNightID))
    }

    func executeCapturedClubAction() {
        guard let capturedClubAction else { return }
        shellState.request(.club(capturedClubAction))
    }

    func removeClubMovie() {
        movieStore.movies.removeAll { $0.id == Self.movieID }
    }

    func removeClubNight() {
        guard let groupID = movieStore.currentGroupId else { return }
        movieNightStore.eventsByGroup[groupID]?.removeAll { $0.id == AppShellUITestClubData.nextNightID }
    }
}
#endif
