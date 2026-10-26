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
        contextProvider = { [weak movieStore, weak userStore] in
            Self.liveContext(movieStore: movieStore, userStore: userStore)
        }
        inputProvider = { [weak self, weak movieStore, weak movieNightStore, weak userStore,
                           weak goalsStore, weak displaySettings, weak activityModel] in
            let context = Self.liveContext(movieStore: movieStore, userStore: userStore)
            let groupID = movieStore?.currentGroupId ?? ""
            return ClubHomeSnapshotInput(
                context: context,
                movies: movieStore?.movies ?? [],
                events: (movieNightStore?.eventsByGroup[groupID] ?? []).map { .init(event: $0) },
                responses: (movieNightStore?.responsesByGroup[groupID] ?? []).map { .init(response: $0) },
                goalsByYear: goalsStore?.activeContext == context.writeContext ? (goalsStore?.goalsByYear ?? [:]) : [:],
                activity: activityModel?.snapshot(for: context.personalRatingContext),
                ratingDisplayMode: displaySettings?.ratingDisplayMode ?? .ratingAverage,
                now: self?.now() ?? Date(), calendar: self?.calendar() ?? .current,
                timeZone: self?.timeZone() ?? .current
            )
        }

        observe(movieStore.$movies)
        observe(movieStore.$backlogMovies)
        observe(movieStore.$currentGroupId)
        observe(userStore.$users)
        observe(userStore.$selectedUser)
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

    private static func liveContext(movieStore: MovieStore?, userStore: UserStore?) -> ClubHomeContext {
        let personal = ContentPersonalRatingContext(
            groupId: movieStore?.currentGroupId, userGroupId: userStore?.currentGroupId,
            selectedUser: userStore?.selectedUser, members: userStore?.users ?? [],
            writeContext: movieStore?.ratingWriteContext ?? ContentPersonalRatingContext.unavailable.writeContext
        )
        return ClubHomeContext(writeContext: personal.writeContext, personalRatingContext: personal)
    }
}
