#if DEBUG
import Foundation

extension AppShellUITestFixture {
    /// Only the second member accepts. The selected proposer has the opposite
    /// preference, so using the selected profile would return the wrong film.
    static func nightRecommendationHistory(groupID: String) -> [Movie] {
        let proposerID = members[0].id
        return AppShellUITestBacklogTaste.watched(groupID: groupID).map { source in
            var movie = source
            for index in movie.ratings.indices where movie.ratings[index].reviewerId == proposerID {
                movie.ratings[index].fazitScore = source.genreIds == [28] ? 1 : 10
            }
            return movie
        }
    }

    func prepareRecommendationNight(groupID: String) {
        let proposer = Self.members[0]
        let guest = Self.members[1]
        let now = AppShellUITestClubData.now
        let created = now.addingTimeInterval(-600)
        let id = groupID == Self.groupA ? AppShellUITestClubData.nextNightID
            : UUID(uuidString: "77777777-7777-4777-8777-777777777711")!
        let evening = MovieNightEvent(id: id, groupId: groupID,
            proposedStart: now.addingTimeInterval(86_400), createdAt: created, updatedAt: created,
            proposerUserId: proposer.id, proposerName: proposer.name, status: .open)
        movieNightStore.eventsByGroup[groupID] = [evening]
        movieNightStore.responsesByGroup[groupID] = [
            MovieNightResponse(eventId: id, userId: guest.id, userName: guest.name,
                               decision: .accepted, respondedAt: now.addingTimeInterval(-60))
        ]
        movieNightStore.activityByGroup[groupID] = []
    }
}
#endif
