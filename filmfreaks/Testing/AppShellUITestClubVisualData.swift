#if DEBUG
import Foundation

/// Opt-in additions to the existing isolated shell fixture, never production data.
@MainActor
enum AppShellUITestClubVisualData {
    static var hasVisualActivity: Bool {
        AppShellUITestConfiguration.clubAvatarScenario != nil
            || ["visual-activities", "historical-actor"].contains(AppShellUITestConfiguration.clubScenario)
    }

    static var goals: [Int: Int] {
        switch AppShellUITestConfiguration.clubScenario {
        case "goal-suggested": return [:]
        case "goal-exceeded": return [2030: 3]
        case "goal-invalid": return [2030: 0]
        default: return [2030: 12]
        }
    }

    static func movies(_ originals: [Movie], groupID: String) -> [Movie] {
        var movies = originals
        if AppShellUITestConfiguration.clubArtworkScenario == "browsing" {
            movies.append(contentsOf: AppShellUITestBrowsingArtwork.movies(groupID: groupID))
        }
        let scenario = AppShellUITestConfiguration.clubScenario
        if scenario == "many-tasks" {
            for index in 7...10 {
                var movie = Movie(id: UUID(uuidString: String(format: "88888888-8888-4888-8888-%012d", index))!,
                    title: "Weiterer offener Club-Film \(index)", year: "2030",
                    watchedDate: AppShellUITestClubData.now.addingTimeInterval(-Double(index * 86_400)))
                movie.groupId = groupID
                movies.append(movie)
            }
        }
        if ["ratings-current", "ratings-incomplete", "ratings-current-error", "no-open-tasks"].contains(scenario) {
            let user = AppShellUITestFixture.members[0]
            movies = movies.map { movie in
                var movie = movie
                if !movie.ratings.contains(where: { $0.reviewerId == user.id }) {
                    movie.ratings.append(Rating(reviewerId: user.id, reviewerName: user.name, scores: [:],
                        comment: "Lokal vorhandene Textbewertung."))
                }
                return movie
            }
            if scenario == "ratings-incomplete" {
                movies[0].ratings = [
                    Rating(reviewerName: user.name, scores: [:], comment: "Historischer Beitrag A"),
                    Rating(reviewerName: user.name, scores: [:], comment: "Historischer Beitrag B")
                ]
            }
        }
        if scenario == "undated" {
            movies = movies.map { var movie = $0; movie.watchedDate = nil; return movie }
        } else if scenario == "mixed-dates" {
            movies[0].watchedDate = nil
        }
        if let artwork = AppShellUITestConfiguration.clubArtworkScenario, artwork != "missing" {
            for index in movies.indices { movies[index].posterPath = "/club-task-\(index).png" }
        }
        if hasVisualActivity {
            let actor = AppShellUITestFixture.members[1]
            movies[0].addedAt = AppShellUITestClubData.now.addingTimeInterval(-5)
            movies[0].addedById = actor.id
            movies[0].addedByName = actor.name
            movies[1].ratings[0].updatedAt = AppShellUITestClubData.now.addingTimeInterval(-10)
        }
        return movies
    }

    static func activities(_ originals: [MovieNightActivityEvent]) -> [MovieNightActivityEvent] {
        guard hasVisualActivity, var first = originals.first else { return originals }
        first.createdAt = AppShellUITestClubData.now.addingTimeInterval(-15)
        if AppShellUITestConfiguration.clubScenario == "historical-actor" {
            first.actorUserId = UUID(uuidString: "99999999-0000-4000-8000-000000000000")!
        }
        return [first]
    }
}

extension AppShellUITestFixture {
    func changeClubAvatar() {
        userStore.users = userStore.users.map { user in
            var user = user
            user.avatarVersion = "avatar-v2"
            return user
        }
        if let selected = userStore.selectedUser {
            userStore.selectedUser = userStore.users.first { $0.id == selected.id }
        }
    }
}
#endif
