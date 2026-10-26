import Foundation
@testable import filmfreaks

nonisolated struct ClubHomeTestFixture {
    let member = User(id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!, name: "Marc")
    let activation = MovieRatingWriteContext(
        groupId: "club", activationID: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAAA")!
    )

    var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(secondsFromGMT: 0)!
        return value
    }

    var now: Date { date(year: 2026, month: 10, day: 18, hour: 12) }

    func context(
        selected: User? = nil, members: [User]? = nil, userGroup: String? = "club",
        personalWriteContext: MovieRatingWriteContext? = nil, baselineIDs: [UUID: UUID] = [:]
    ) -> ClubHomeContext {
        ClubHomeContext(
            writeContext: activation,
            personalRatingContext: ContentPersonalRatingContext(
                groupId: "club", userGroupId: userGroup, selectedUser: selected ?? member,
                members: members ?? [member], writeContext: personalWriteContext ?? activation,
                baselineRatingIDs: baselineIDs
            )
        )
    }

    func input(
        movies: [Movie] = [], events: [ClubHomeMovieNightInput] = [],
        responses: [ClubHomeMovieNightResponseInput] = [],
        context: ClubHomeContext? = nil, goals: [Int: Int] = [:],
        activity: ContentActivityPreviewSnapshot? = nil, now: Date? = nil,
        timeZone: TimeZone? = nil
    ) -> ClubHomeSnapshotInput {
        ClubHomeSnapshotInput(
            context: context ?? self.context(), movies: movies, events: events,
            responses: responses, goalsByYear: goals, activity: activity,
            now: now ?? self.now, calendar: calendar, timeZone: timeZone ?? calendar.timeZone
        )
    }

    func event(
        _ number: Int, start: Date? = nil, status: MovieNightEvent.Status = .open,
        group: String = "club"
    ) -> ClubHomeMovieNightInput {
        ClubHomeMovieNightInput(
            id: uuid(number), groupId: group, proposedStart: start ?? now.addingTimeInterval(3_600),
            proposerUserId: member.id, proposerName: member.name, status: status
        )
    }

    func response(
        event: ClubHomeMovieNightInput, user: User? = nil, decision: MovieNightResponse.Decision
    ) -> ClubHomeMovieNightResponseInput {
        ClubHomeMovieNightResponseInput(
            eventId: event.id, userId: (user ?? member).id, decision: decision, respondedAt: now
        )
    }

    func movie(_ number: Int, title: String = "Film", watched: Date? = nil, ratings: [Rating] = []) -> Movie {
        Movie(id: uuid(number), title: title, year: "2026", ratings: ratings, watchedDate: watched)
    }

    func uuid(_ number: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", number))!
    }

    func date(year: Int, month: Int, day: Int, hour: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }
}
