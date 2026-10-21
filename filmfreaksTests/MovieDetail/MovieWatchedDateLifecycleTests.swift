import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieWatchedDateLifecycleTests {
    @Test(arguments: ["unknown", "known", "backlog"])
    func actualDetailAppearanceTabAndLayoutChangesPreserveDiskAndMovieOutbox(kind: String) async throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        let id = kind == "known" ? fixture.knownID : kind == "backlog" ? fixture.backlogID : fixture.unknownID
        let watched = fixture.store.movies
        let backlog = fixture.store.backlogMovies
        let watchedURL = fixture.resources.persistence.fileURLForTesting(kind: .watchedMovies, groupId: nil)
        let backlogURL = fixture.resources.persistence.fileURLForTesting(kind: .backlogMovies, groupId: nil)
        let watchedBytes = try Data(contentsOf: watchedURL)
        let backlogBytes = try Data(contentsOf: backlogURL)
        try await fixture.mount(id, isBacklog: kind == "backlog")
        let target = try #require(fixture.editor.target)
        let counterKey = "Onboarding_Default_detailOpenCount"
        let firstCount = fixture.resources.defaults.integer(forKey: counterKey)
        #expect(firstCount > 0)
        fixture.tab = 1
        try await dataSafetyEventually("Der andere native Tab wurde nicht sichtbar.") {
            fixture.otherTabAppearances > 0
        }
        fixture.width = 768
        fixture.textSize = .accessibility3
        fixture.tab = 0
        try await dataSafetyEventually("Beim Tabwechsel erschien das Detail nicht erneut.") {
            fixture.resources.defaults.integer(forKey: counterKey) > firstCount
        }
        #expect(fixture.editor.target == target)
        fixture.resources.persistence.flushPendingWritesForTesting()
        #expect(fixture.store.movies == watched)
        #expect(fixture.store.backlogMovies == backlog)
        #expect(try Data(contentsOf: watchedURL) == watchedBytes)
        #expect(try Data(contentsOf: backlogURL) == backlogBytes)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
        #expect(fixture.store.pendingCloudChangesCount == 0)
        #expect(fixture.transport.calls == 0)
    }

    @Test func actualAppearanceKeepsAnExistingPendingMutationAndItsToken() async throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        fixture.store.movies[1].title = "Bereits ausstehende Änderung"
        fixture.store.persistence.flushPendingWritesForTesting()
        let pending = try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil)
        #expect(pending.count == 1)
        #expect(fixture.store.pendingCloudChangesCount == 1)
        try await fixture.mount(fixture.unknownID)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil) == pending)
        #expect(fixture.store.pendingCloudChangesCount == 1)
        #expect(fixture.store.movies[0].watchedDate == nil)
    }

    @Test func statsAndTimelineInputsAndFilteredResultsStayIdenticalAfterActualOpening() async throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        let input = fixture.store.movies
        let beforeStats = stats(input)
        let beforeTimeline = timeline(input)
        #expect(beforeStats.filteredMovies.map(\.id) == [fixture.knownID])
        #expect(beforeTimeline.filteredMovies.map(\.id) == [fixture.knownID])
        try await fixture.mount(fixture.unknownID)
        let afterStats = stats(fixture.store.movies)
        let afterTimeline = timeline(fixture.store.movies)
        #expect(fixture.store.movies == input)
        #expect(afterStats.moviesForCurrentTimeRange == beforeStats.moviesForCurrentTimeRange)
        #expect(afterStats.filteredMovies == beforeStats.filteredMovies)
        #expect(afterStats.availableLocations == beforeStats.availableLocations)
        #expect(afterStats.mostRecentWatchedDate == beforeStats.mostRecentWatchedDate)
        #expect(afterStats.totalRatingsCount == beforeStats.totalRatingsCount)
        #expect(afterTimeline == beforeTimeline)
        #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil).isEmpty)
    }

    private func stats(_ movies: [Movie]) -> StatsSnapshot {
        StatsSnapshotBuilder.computeSnapshot(
            movies: movies, users: [], ratingDisplayMode: .ratingAverage,
            selectedRange: .all, selectedLocationFilter: nil
        )
    }

    private func timeline(_ movies: [Movie]) -> TimelineSnapshot {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return TimelineSnapshotBuilder.build(
            movies: movies, filterMode: .range, selectedRange: .all,
            selectedYear: 2026, today: Date(timeIntervalSince1970: 1_790_000_000), calendar: calendar
        )
    }
}
