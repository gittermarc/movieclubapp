import Foundation
@testable import filmfreaks

nonisolated enum ClubHomeDashboardTestData {
    static let longTitle = "Ein außergewöhnlich langer vollständiger Filmtitel über eine unvergessliche gemeinsame Reise und ihre vielen überraschenden Begegnungen"
    static let longError = String(repeating: "Die aktuellen Club-Daten konnten nicht vollständig geladen werden. Der zuletzt verfügbare Stand bleibt erhalten. ", count: 4)

    static func snapshot(_ scenario: String = "full") -> ClubHomeSnapshot {
        let fixture = ClubHomeTestFixture()
        let members = [fixture.member, User(id: fixture.uuid(90), name: "Ein weiteres Clubmitglied")]
        var movies = (1...7).map { index in
            var movie = fixture.movie(index, title: index == 1 ? longTitle : "Gemeinsamer Film \(index)",
                watched: fixture.now.addingTimeInterval(-Double(index * 86_400)))
            movie.groupId = "club"
            movie.posterPath = scenario == "missing-image" ? nil : "/local-poster-\(index).png"
            if index >= 4 || scenario == "no-open-tasks" {
                movie.ratings = members.enumerated().map { position, user in
                    Rating(id: fixture.uuid(1_000 + index * 10 + position), reviewerId: user.id,
                        reviewerName: user.name, scores: [.suspense: 2], comment: "Lokaler Beitrag.",
                        fazitScore: user.id == fixture.member.id ? 8 : 7,
                        updatedAt: fixture.now.addingTimeInterval(-Double(index * 3_600)))
                }
            }
            return movie
        }
        if scenario == "empty" { movies = [] }
        if scenario == "undated" {
            movies = movies.map { var movie = $0; movie.watchedDate = nil; return movie }
        }
        let context = ClubHomeContext(writeContext: fixture.activation,
            personalRatingContext: ContentPersonalRatingContext(groupId: "club",
                userGroupId: scenario == "members-unavailable" ? "other" : "club",
                selectedUser: scenario == "no-profile" || scenario == "no-members" ? nil : fixture.member,
                members: scenario == "no-members" ? [] : members, writeContext: fixture.activation),
            personalActivationID: fixture.uuid(99))
        let movieRef = MovieNightMovieRef(movieId: fixture.uuid(91), title: longTitle, year: "2026",
            posterPath: scenario == "missing-image" ? nil : "/local-night.png", tmdbId: nil)
        let nights = scenario == "no-night" ? [] : (1...4).map { index in
            ClubHomeMovieNightInput(id: fixture.uuid(100 + index), groupId: "club",
                proposedStart: fixture.now.addingTimeInterval(Double(index * 86_400)),
                proposerUserId: members[1].id, proposerName: members[1].name,
                status: .scheduled, suggestedMovie: scenario == "no-film" ? nil : movieRef)
        }
        let responses = scenario == "no-open-tasks" ? nights.map {
            fixture.response(event: $0, decision: .accepted)
        } : []
        let activity = (1...3).map { index in
            UnifiedGroupActivityEvent(movieEvent: GroupActivityEvent(kind: .movieRated,
                date: fixture.now.addingTimeInterval(-Double(index * 600)), actorName: members[1].name,
                actorId: members[1].id, movieId: fixture.uuid(index), movieTitle: longTitle,
                movieYear: "2026", posterPath: "/local-activity.png", ratingValue: 8))
        }
        let source = ClubHomeSourceState(isLoading: scenario == "loading",
            refreshMessage: scenario == "error" || scenario == "unavailable" ? longError : nil,
            isCollectionAvailable: scenario != "unavailable")
        return ClubHomeSnapshotBuilder.build(input: ClubHomeSnapshotInput(context: context,
            movies: movies, events: nights, responses: responses,
            goalsByYear: scenario == "suggested" ? [:] : [2026: scenario == "goal-invalid" ? 0 : 3],
            activity: ContentActivityPreviewSnapshot(items: activity, allItems: activity),
            sourceState: source, now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone))
    }
}
