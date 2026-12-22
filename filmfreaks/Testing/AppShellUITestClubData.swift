#if DEBUG
import Foundation

/// Extra data is opt-in so the existing shell, list and draft regressions keep their fixture.
@MainActor
enum AppShellUITestClubData {
    static let nextNightID = UUID(uuidString: "77777777-7777-4777-8777-777777777701")!
    static var pendingNightIDs: [UUID] { (2...(AppShellUITestConfiguration.clubScenario == "many-tasks" ? 7 : 4)).map {
        UUID(uuidString: String(format: "77777777-7777-4777-8777-77777777770%d", $0))!
    } }
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }
    static var now: Date {
        calendar.date(from: DateComponents(year: 2030, month: 10, day: 18, hour: 12))!
    }

    static func makeModel(measuring: Bool = false) -> ClubHomeModel {
        guard measuring || AppShellUITestConfiguration.usesClubHomeData
                || AppShellUITestConfiguration.usesBacklogTaste else { return ClubHomeModel() }
        let clock = now
        let calendar = calendar
        return ClubHomeModel(now: { clock }, calendar: { calendar }, timeZone: { calendar.timeZone })
    }

    static func movies(groupID: String) -> [Movie] {
        let members = AppShellUITestFixture.members
        let prefix = groupID == AppShellUITestFixture.groupA ? "" : "Andere Gruppe: "
        var missing = Movie(id: AppShellUITestFixture.movieID,
            title: prefix + "Lokaler Club-Testfilm mit einem sehr langen Titel für schmale Fenster und große Schrift",
            year: "2030", watchedDate: now.addingTimeInterval(-3_600))
        missing.groupId = groupID
        // Seed an unrated library before first appearance, so the real onboarding
        // check never records a completed rating step for this isolated scenario.
        if AppShellUITestConfiguration.clubCinemaPreset != nil,
           AppShellUITestConfiguration.clubScenario == "theme-onboarding" {
            return [missing]
        }
        var result = [missing]
        for number in 1...4 {
            let id = number == 1 ? AppShellUITestFixture.ratedMovieID
                : UUID(uuidString: String(format: "88888888-8888-4888-8888-%012d", number))!
            var movie = Movie(id: id, title: prefix + "Gemeinsam bewerteter Club-Film \(number)", year: "2030",
                ratings: members.enumerated().map { index, user in
                    Rating(reviewerId: user.id, reviewerName: user.name, scores: [.suspense: 2],
                        comment: "Eine vorhandene gemeinsame Bewertung.", fazitScore: 7 + index,
                        updatedAt: now.addingTimeInterval(-Double(number * 3_600 + index)))
                }, watchedDate: now.addingTimeInterval(-Double(number * 86_400)),
                addedAt: now.addingTimeInterval(-Double(number * 86_400 + 3_600)),
                addedById: members[1].id, addedByName: members[1].name)
            movie.groupId = groupID
            result.append(movie)
        }
        for number in 5...6 {
            var movie = Movie(id: UUID(uuidString: String(format: "88888888-8888-4888-8888-%012d", number))!,
                title: prefix + "Noch offener Club-Film \(number)", year: "2030",
                watchedDate: now.addingTimeInterval(-Double(number * 86_400)))
            movie.groupId = groupID
            result.append(movie)
        }
        return AppShellUITestClubVisualData.movies(result, groupID: groupID)
    }

    static func events(groupID: String) -> [MovieNightEvent] {
        let user = AppShellUITestFixture.members[1]
        let hasPoster = AppShellUITestConfiguration.clubArtworkScenario.map { $0 != "missing" } ?? false
        let poster = groupID == AppShellUITestFixture.groupA ? "/club-artwork-a.png" : "/club-artwork-b.png"
        let snapshot = MovieNightMovieRef(movieId: AppShellUITestFixture.backlogID,
            title: "Ein langer Filmvorschlag aus dem Backlog für unseren nächsten gemeinsamen Filmabend",
            year: "2030", posterPath: hasPoster ? poster : nil, tmdbId: nil)
        return ([nextNightID] + pendingNightIDs).enumerated().map { index, id in
            MovieNightEvent(id: id, groupId: groupID,
                proposedStart: now.addingTimeInterval(Double((index + 1) * 86_400)),
                createdAt: now.addingTimeInterval(-Double(index + 1) * 600),
                updatedAt: now.addingTimeInterval(-Double(index + 1) * 600),
                proposerUserId: user.id, proposerName: user.name,
                suggestedMovie: AppShellUITestConfiguration.clubScenario == "no-film" ? nil : snapshot,
                note: "Isolierter Club-Termin \(index + 1)",
                status: index == 0 && AppShellUITestConfiguration.clubScenario != "proposed" ? .scheduled : .open)
        }
    }

    static func responses() -> [MovieNightResponse] {
        let members = AppShellUITestFixture.members
        // A proposal cannot have unanimous acceptance, including across midnight.
        let proposed = ["proposed", "night-proposed"].contains(AppShellUITestConfiguration.clubScenario)
        let ownDecision: MovieNightResponse.Decision
        switch AppShellUITestConfiguration.clubScenario {
        case "pending": ownDecision = .pending
        case "declined": ownDecision = .declined
        default: ownDecision = .accepted
        }
        return members.map { user in
            MovieNightResponse(eventId: nextNightID, userId: user.id, userName: user.name,
                decision: user.id == members[0].id ? ownDecision
                    : (proposed && user.id == members[1].id ? .pending : .accepted),
                respondedAt: now.addingTimeInterval(-600))
        } + pendingNightIDs.flatMap { id in
            let respondents = AppShellUITestConfiguration.clubScenario == "no-open-tasks" ? members : [members[1]]
            return respondents.map { user in
                MovieNightResponse(eventId: id, userId: user.id, userName: user.name,
                    decision: .accepted, respondedAt: now.addingTimeInterval(-300))
            }
        }
    }

    static func activities(groupID: String) -> [MovieNightActivityEvent] {
        let result = events(groupID: groupID).enumerated().map { index, event in
            MovieNightActivityEvent(id: UUID(uuidString: String(format: "99999999-9999-4999-8999-%012d", index + 1))!,
                groupId: groupID, kind: index == 0 ? .statusChanged : .proposed,
                createdAt: now.addingTimeInterval(-Double(index + 1) * 30), eventId: event.id,
                eventStart: event.proposedStart, actorUserId: event.proposerUserId,
                actorName: event.proposerName, decision: nil, newStatus: event.status, note: nil)
        }
        return AppShellUITestClubVisualData.activities(result)
    }
}
#endif
