#if DEBUG
import Foundation

@MainActor
enum AppShellUITestPlanningData {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-planning")
    }

    static var usesCalendarViewport: Bool {
        isEnabled && ProcessInfo.processInfo.arguments.contains("-shell-ui-calendar-viewport")
            && !ProcessInfo.processInfo.arguments.contains("-tmc-performance")
    }

    static func movies(groupID: String) -> [Movie] {
        let count = ProcessInfo.processInfo.arguments.contains("-planning-single-candidate") ? 1 : 3
        return (1...count).map { index in
            let id = index == 1 ? AppShellUITestFixture.backlogID
                : UUID(uuidString: String(format: "7F000000-0000-4000-8000-%012d", index + 10))!
            var movie = Movie(id: id,
                title: "Lokaler Planungsfilm \(index) – Ein sehr langer Filmtitel für schmale Fenster und große Schrift",
                year: "2026")
            movie.groupId = groupID
            return movie
        }
    }

    static func events(groupID: String) -> [MovieNightEvent] {
        let calendar = Calendar.current
        // The isolated completion coordinator supplies the same fixed instant
        // when the real planning view chooses its initially selected day.
        let day = calendar.startOfDay(for: usesCalendarViewport ? AppShellUITestClubData.now : .now)
        let user = AppShellUITestFixture.members[0]
        return (1...3).map { index in
            let start = calendar.date(bySettingHour: 19 + index, minute: 0, second: 0, of: day) ?? day
            return MovieNightEvent(id: UUID(uuidString: String(format: "7F000000-0000-4000-8000-%012d", index))!,
                groupId: groupID, proposedStart: start, createdAt: day, updatedAt: day,
                proposerUserId: user.id, proposerName: user.name,
                suggestedMovie: MovieNightMovieRef(movie: movies(groupID: groupID)[0]),
                note: "Lokaler Filmabend \(index) mit vollständiger Beschriftung",
                status: index == 3 ? .cancelled : (index == 1 ? .scheduled : .open))
        }
    }
}
#endif
