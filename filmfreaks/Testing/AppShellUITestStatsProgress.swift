#if DEBUG
import Foundation
import Combine

/// Controlled optional work inside the existing isolated shell. The count is
/// logical fixture person requests, not a measurement of real HTTP requests.
@MainActor
final class AppShellUITestStatsProgress: ObservableObject {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-stats-progress")
    }

    @Published private(set) var selectedPersonCount = 0
    @Published private(set) var loadCount = 0
    private var values: [Int: Double] = [:]
    private var pending: [CheckedContinuation<StatsPopularityClient.Outcome, any Error>] = []

    var client: StatsPopularityClient {
        StatsPopularityClient(snapshot: { self.values }, preload: { ids in
            self.loadCount += 1
            self.selectedPersonCount += ids.filter { $0 > 0 && self.values[$0] == nil }.count
            return try await withCheckedThrowingContinuation { self.pending.append($0) }
        })
    }

    func complete(fails: Bool = false) {
        let waiting = pending
        pending = []
        if !fails {
            values = Dictionary(uniqueKeysWithValues: (1...80).map { (920_000 + $0, Double($0)) })
        }
        for continuation in waiting {
            if fails { continuation.resume(throwing: URLError(.notConnectedToInternet)) }
            else { continuation.resume(returning: .available) }
        }
    }

    static func makeDetailsModel() -> StatsPersonDetailsModel {
        StatsPersonDetailsModel(fetchDetails: { id in
            TMDbPersonDetails(id: id, name: "Lokaler Darsteller \(id - 920_000)",
                biography: "Ausschließlich lokale Personendaten der isolierten Statistik-Fixture.",
                birthday: nil, deathday: nil, place_of_birth: nil, profile_path: nil, homepage: nil,
                known_for_department: "Acting", also_known_as: nil, popularity: nil)
        })
    }

    static func movies(groupID: String) -> [Movie] {
        let cast = (1...80).map { CastMember(personId: 920_000 + $0, name: String(format: "Darsteller %03d", $0)) }
        let count = AppShellUITestConfiguration.usesMonthActions ? 4 : 3
        return (1..<(count + 1)).map { index in
            var movie = Movie(title: "Lokaler Statistikfilm \(index)", year: "2026",
                ratings: [Rating(reviewerId: AppShellUITestFixture.members[0].id,
                    reviewerName: AppShellUITestFixture.members[0].name, scores: [:], fazitScore: 6 + index)],
                watchedDate: watchedDate(for: index),
                watchedLocation: index == 2 ? "Zuhause" : "Kino",
                genres: ["Drama", "Komödie"],
                suggestedBy: AppShellUITestFixture.members[0].name, cast: cast)
            movie.groupId = groupID
            if AppShellUITestConfiguration.usesMonthActions { movie.posterPath = "/isolated-month-\(index).png" }
            return movie
        }
    }

    private static func watchedDate(for index: Int) -> Date {
        guard AppShellUITestConfiguration.usesMonthActions else {
            return Date().addingTimeInterval(-Double(index) * 86_400)
        }
        // Both a different year and a different month must stay out of October 2026.
        let components = DateComponents(year: index == 3 ? 2025 : 2026,
            month: index == 4 ? 9 : 10, day: 12 + index, hour: 12)
        guard let date = AppShellUITestClubData.calendar.date(from: components) else {
            preconditionFailure("Ungültiges Sichtungsdatum in der Statistik-Fixture.")
        }
        return date
    }
}
#endif
