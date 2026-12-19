import Foundation
import Combine

extension ClubHomeModel {
    func bind(
        movieStore: MovieStore, movieNightStore: MovieNightStore, userStore: UserStore,
        goalsStore: GoalsStore, displaySettings: DisplaySettings,
        activityModel: ContentActivityPreviewModel
    ) {
        let identities = [ObjectIdentifier(movieStore), ObjectIdentifier(movieNightStore),
                          ObjectIdentifier(userStore), ObjectIdentifier(goalsStore),
                          ObjectIdentifier(displaySettings), ObjectIdentifier(activityModel)]
        guard boundSourceIDs != identities else { return }
        stop()
        boundSourceIDs = identities
        contextProvider = { [weak self, weak movieStore, weak userStore] in
            Self.liveContext(movieStore: movieStore, userStore: userStore,
                             personalActivationID: self?.personalActivationID)
        }
        inputProvider = { [weak self, weak movieStore, weak movieNightStore, weak userStore,
                           weak goalsStore, weak displaySettings, weak activityModel] in
            let context = Self.liveContext(movieStore: movieStore, userStore: userStore,
                                           personalActivationID: self?.personalActivationID)
            let groupID = movieStore?.currentGroupId ?? ""
            return ClubHomeSnapshotInput(
                context: context,
                movies: movieStore?.movies ?? [],
                events: (movieNightStore?.eventsByGroup[groupID] ?? []).map { .init(event: $0) },
                responses: (movieNightStore?.responsesByGroup[groupID] ?? []).map { .init(response: $0) },
                goalsByYear: goalsStore?.activeContext == context.writeContext ? (goalsStore?.goalsByYear ?? [:]) : [:],
                areGoalsAvailable: goalsStore?.activeContext == context.writeContext,
                activity: activityModel?.snapshot(for: context.personalRatingContext),
                ratingDisplayMode: displaySettings?.ratingDisplayMode ?? .ratingAverage,
                sourceState: Self.sourceState(movieStore: movieStore, movieNightStore: movieNightStore,
                                              userStore: userStore, expected: context.writeContext),
                now: self?.now() ?? Date(), calendar: self?.calendar() ?? .current,
                timeZone: self?.timeZone() ?? .current
            )
        }

        observe(movieStore.$movies)
        observe(movieStore.$backlogMovies)
        observe(movieStore.$currentGroupId)
        observe(movieStore.$lastCloudSyncError)
        observe(movieStore.$isRepairingMovieCache)
        observe(movieStore.$movieCacheRecoveryState)
        observePersonalContext(userStore.$users)
        observePersonalContext(userStore.$selectedUser)
        observePersonalContext(userStore.$groupActivationID)
        observePersonalContext(movieStore.$ratingGroupActivationID)
        observe(userStore.$lastCloudSyncErrorMessage)
        observe(movieNightStore.$isLoaded)
        observe(movieNightStore.$localPersistenceError)
        observe(movieNightStore.$lastCloudSyncErrorByGroup)
        observe(movieNightStore.$pollCloudReadByGroup)
        observe(movieNightStore.$eventsByGroup)
        observe(movieNightStore.$responsesByGroup)
        observe(goalsStore.$activeContext)
        observe(goalsStore.$goalsByYear)
        observe(displaySettings.$ratingDisplayMode)
        observe(activityModel.$revision)
        refresh()
    }

    private func observe<P: Publisher>(_ publisher: P) where P.Failure == Never {
        publisher.dropFirst().sink { [weak self] _ in
            self?.sourceWillChange()
        }.store(in: &observations)
    }

    /// A profile A -> B -> A roundtrip must not revive an old visible action.
    /// Retire the epoch synchronously in willSet, before SwiftUI can deliver a tap.
    private func observePersonalContext<P: Publisher>(_ publisher: P)
    where P.Failure == Never, P.Output: Equatable {
        publisher.removeDuplicates().dropFirst().sink { [weak self] _ in
            self?.personalActivationID = UUID()
            self?.sourceWillChange()
        }.store(in: &observations)
    }

    static func liveContext(
        movieStore: MovieStore?, userStore: UserStore?, personalActivationID: UUID? = nil
    ) -> ClubHomeContext {
        let personal = ContentPersonalRatingContext(
            groupId: movieStore?.currentGroupId, userGroupId: userStore?.currentGroupId,
            selectedUser: userStore?.selectedUser, members: userStore?.users ?? [],
            writeContext: movieStore?.ratingWriteContext ?? ContentPersonalRatingContext.unavailable.writeContext
        )
        return ClubHomeContext(writeContext: personal.writeContext, personalRatingContext: personal,
                               personalActivationID: personalActivationID)
    }

    private static func sourceState(
        movieStore: MovieStore?, movieNightStore: MovieNightStore?, userStore: UserStore?,
        expected: MovieRatingWriteContext
    ) -> ClubHomeSourceState {
        let groupID = movieStore?.currentGroupId ?? ""
        let cacheAvailable = movieStore.map { $0.cacheLoadErrors[$0.groupKey($0.currentGroupId)] == nil } ?? false
        let syncMessage = ClubHomeRefreshMessage.project(
            movieIssue: movieStore?.lastCloudSyncError,
            memberIssue: userStore?.lastCloudSyncErrorMessage,
            movieNightIssue: movieNightStore?.lastCloudSyncErrorByGroup[groupID],
            pollRead: movieNightStore?.pollCloudReadByGroup[groupID]
        )
        let message: String?
        if !cacheAvailable {
            message = "Die Filmsammlung konnte nicht vollständig geladen werden. Öffne die Einstellungen zur Datenwiederherstellung."
        } else if let issue = movieNightStore?.localPersistenceError {
            message = "Die gespeicherten Filmabende konnten nicht bestätigt werden: \(issue)"
        } else if let syncMessage {
            message = syncMessage
        } else {
            message = nil
        }
        // Check the shared read gate only. No indexing, rating resolution or year calculation here.
        let canReadReview: Bool
        if let movieStore, let userStore {
            canReadReview = MovieTasteSource.capture(movies: movieStore, users: userStore,
                expected: expected, memberActivationID: userStore.groupActivationID) != nil
        } else {
            canReadReview = false
        }
        return ClubHomeSourceState(
            isLoading: (movieNightStore?.isLoaded != true && movieNightStore?.localPersistenceError == nil)
                || movieStore?.isRepairingMovieCache == true,
            refreshMessage: message, isCollectionAvailable: cacheAvailable,
            isYearInReviewAvailable: canReadReview
        )
    }
}
