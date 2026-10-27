import Foundation
import CloudKit
import Combine

extension FilmfreaksLiveAppEnvironment {
    func installRefreshOwnership() {
        let movies = movieStore, members = userStore, nights = movieNightStore
        let goals = goalsStore, groups = groupStore, network = networkMonitor
        appRefresh.configure(services: AppRefreshServices(
            currentContext: { movies.ratingWriteContext },
            discover: { await groups.refresh() },
            isDiscoveryCurrent: { groups.isCurrent($0) },
            alignContext: { context in
                members.activate(context: context)
                nights.activate(context: context)
                goals.activate(context: context)
            },
            flushPending: { context, retryRatings in
                guard movies.ratingWriteContext == context else { return }
                if retryRatings { movies.retryPendingRatings(groupId: context.groupId) }
                movies.flushPendingCloudChanges()
                members.flushPendingMemberCloudChanges()
                nights.flushPendingCloudChanges()
            },
            refreshMovies: { await movies.refreshFromCloudResult(context: $0, force: $1) },
            refreshMembers: { await members.refreshFromCloudResult(context: $0, force: $1) },
            refreshMovieNights: { await nights.refreshFromCloudResult(context: $0, force: $1) },
            refreshGoals: { await goals.syncFromCloudResult(context: $0) },
            invalidateReads: {
                movies.invalidateCloudRefreshRuntime()
                members.invalidateRefreshSession()
                nights.invalidateRefreshSession()
                goals.invalidateRefreshSession()
            },
            networkIsAvailable: { network.isConnected },
            invalidateDiscovery: { groups.invalidateDiscoveryMetadata() }
        ))
        let completion = movieNightCompletion
        let reminders = movieNightReminders
        appRefresh.didComplete = { [weak completion, weak movies, weak members, weak nights, weak groups, weak reminders] result in
            guard result.isSuccessful else { return }
            AppPushInbox.shared.resumeDeliveryAfterRefresh()
            // Existing process owner, after matching Movie/Member/Night loads.
            // This does not request another refresh or change group/profile.
            let context = result.context
            Task { @MainActor [weak completion, weak movies, weak members, weak nights, weak groups] in
                await completion?.resumePending(context: context)
                guard let movies, let members, let nights, let groups,
                      movies.ratingWriteContext == context else { return }
                let authority = MovieNightPlanningAuthority(movies: movies, users: members, nights: nights, groups: groups)
                await nights.resumePollFinalizations(context: context, authority: authority)
            }
            // Enqueue only: successful mandatory refresh never waits for OS IO.
            // Push release and existing Completion/Poll recovery retain order.
            reminders?.requestReconcile()
        }
        movies.contextDidActivate = { [weak self] context in
            guard let self else { return }
            self.appRefresh.contextDidChange(context)
            self.requestRefresh(.groupActivation)
        }
        let requestRead: @MainActor () -> Void = { [weak self] in
            guard let self else { return }
            let reason: AppRefreshReason = self.groupStore.discovery.phase == .notLoaded ? .routingChanged : .appActivation
            self.requestRefresh(reason)
        }
        movies.requestAppRefresh = requestRead
        members.requestAppRefresh = requestRead
        nights.requestAppRefresh = requestRead
        let coordinator = appRefresh
        let performRead: @MainActor (MovieRatingWriteContext, Bool) async -> Void = { [weak coordinator] context, force in
            guard let coordinator else { return }
            _ = await coordinator.request(reason: force ? .pullToRefresh : .appActivation, context: context)
        }
        movies.performAppRefresh = performRead
        members.performAppRefresh = performRead
        nights.performAppRefresh = performRead
        goals.performAppRefresh = performRead
        groups.requestAppRefresh = { [weak self] in self?.requestRefresh(.shareAccepted) }
        groups.refreshAfterMutation = { [weak self, weak groups] in
            guard let self, let groups else { return nil }
            let context = self.movieStore.ratingWriteContext
            _ = await self.appRefresh.request(reason: .groupsRetry, context: context)
            return groups.discovery
        }
        appRefresh.contextDidChange(movies.ratingWriteContext)
        networkObservation = network.$isConnected.removeDuplicates().sink { [weak self] connected in
            MainActor.assumeIsolated { self?.appRefresh.networkDidChange(isConnected: connected) }
        }
        refreshObservers.append(NotificationCenter.default.addObserver(
            forName: .CKAccountChanged, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.movieNightReminders.accountDidChange()
                self?.appRefresh.accountDidChange()
            }
        })
        requestRefresh(.startup)
    }

    func requestRefresh(_ reason: AppRefreshReason) {
        let context = movieStore.ratingWriteContext
        Task { @MainActor [weak self] in
            guard let self else { return }
            _ = await self.appRefresh.request(reason: reason, context: context)
        }
    }
}
