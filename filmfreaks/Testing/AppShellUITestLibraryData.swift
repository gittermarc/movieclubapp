#if DEBUG
import Foundation

/// Only the simulator's isolated shell session may request these collections.
@MainActor
enum AppShellUITestLibraryData: String {
    case regular
    case accessible

    static var requested: Self? {
        #if targetEnvironment(simulator)
        guard AppShellUITestConfiguration.isEnabled, DataSafetyRuntime.requiresIsolation,
              !DataSafetyRuntime.allowsLiveServices else { return nil }
        let args = ProcessInfo.processInfo.arguments
        let key = "-shell-ui-library-display"
        guard let index = args.firstIndex(of: key), args.indices.contains(index + 1),
              args.allSatisfy({ flag in
                  if flag.hasPrefix("-shell-ui-") { return flag == key || flag == "-shell-ui-start-narrow" }
                  return !flag.hasPrefix("-club-") && !flag.hasPrefix("-tmc-")
                      && !flag.hasPrefix("-planning-") && flag != "-abschluss-acceptance"
              }) else { return nil }
        return Self(rawValue: args[index + 1])
        #else
        return nil
        #endif
    }

    func watched(groupID: String) -> [Movie] {
        let members = AppShellUITestFixture.members
        let own = members[0]
        if self == .accessible {
            let note = Rating(reviewerId: own.id, reviewerName: own.name, scores: [:],
                              comment: "Ein reiner Textbeitrag ohne Zahl.")
            var film = Movie(id: AppShellUITestFixture.movieID,
                title: "Ein langer Titel für einen Abend am anderen Ende der Stadt", year: "2025",
                ratings: [note])
            film.groupId = groupID
            return [film]
        }
        let other = members[1]
        let criteria = Rating(reviewerId: other.id, reviewerName: other.name, scores: [.suspense: 3])
        var first = Movie(id: AppShellUITestFixture.movieID, title: "Lokaler Film", year: "2022",
            ratings: [criteria], posterPath: "/library-film.png", watchedDate: Date(timeIntervalSince1970: 1_700_000_000))
        first.groupId = groupID
        let submitted = Rating(reviewerId: own.id, reviewerName: own.name, scores: [.suspense: 2], fazitScore: 7)
        var second = Movie(id: AppShellUITestFixture.ratedMovieID, title: "Am Hafen", year: "2021",
            ratings: [submitted], posterPath: "/library-harbor.png", watchedDate: Date(timeIntervalSince1970: 1_690_000_000))
        second.groupId = groupID
        return [first, second]
    }

    func backlog(groupID: String) -> [Movie] {
        if self == .accessible { return [] }
        var movie = Movie(id: AppShellUITestFixture.backlogID, title: "Lokaler Backlogfilm", year: "2025",
                          tmdbRating: 7.5)
        movie.groupId = groupID
        return [movie]
    }
}
#endif
