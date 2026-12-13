#if DEBUG
import Foundation

@MainActor
enum AppShellUITestAcceptanceData {
    static func id(_ value: Int) -> UUID {
        UUID(uuidString: String(format: "0A110000-0000-4000-8000-%012d", value))!
    }
    static let datePollID = id(1)
    static let eventID = id(2)
    static let dateOptionID = id(3)
    static let filmPollID = id(20)
    static let filmOptionID = id(21)
    static let alternativeID = id(30)

    static func backlog(groupID: String) -> [Movie] {
        [Movie(id: AppShellUITestFixture.backlogID, title: "Lokaler Backlogfilm", year: "2025"),
         Movie(id: alternativeID, title: "Alternative der Filmabstimmung", year: "2024")].map {
            var movie = $0
            movie.groupId = groupID
            return movie
        }
    }
}
#endif
