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
        let firstAppearance = fixture.detailAppearances
        let firstDisappearance = fixture.detailDisappearances
        let firstOtherAppearance = fixture.otherTabAppearances
        let controllerID = try #require(fixture.detailControllerID)
        fixture.tab = 1
        try await dataSafetyEventually("Der andere native Tab wurde nicht sichtbar.") {
            fixture.nativeSelectedTab == 1 && fixture.otherTabAppearances > firstOtherAppearance
                && fixture.detailDisappearances > firstDisappearance && !fixture.isDetailVisible
        }
        fixture.width = 768
        fixture.textSize = .accessibility3
        fixture.tab = 0
        try await dataSafetyEventually("Beim Tabwechsel erschien das Detail nicht erneut.") {
            fixture.nativeSelectedTab == 0 && fixture.isDetailVisible
                && fixture.detailAppearances > firstAppearance
                && fixture.resources.defaults.integer(forKey: counterKey) > firstCount
        }
        #expect(fixture.detailControllerID == controllerID)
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

    @Test func repeatedNativeTabRoundTripsKeepTheSameDetailAndPendingMovieMutation() async throws {
        let fixture = try MovieWatchedDateTestFixture()
        defer { fixture.cleanup() }
        let index = try #require(fixture.store.movies.firstIndex { $0.id == fixture.unknownID })
        fixture.store.movies[index].title = "Bereits vor dem Tabwechsel ausstehend"
        fixture.resources.persistence.flushPendingWritesForTesting()
        let pending = try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil)
        #expect(pending.count == 1)
        let watched = fixture.store.movies
        let backlog = fixture.store.backlogMovies
        let watchedURL = fixture.resources.persistence.fileURLForTesting(kind: .watchedMovies, groupId: nil)
        let backlogURL = fixture.resources.persistence.fileURLForTesting(kind: .backlogMovies, groupId: nil)
        let watchedBytes = try Data(contentsOf: watchedURL)
        let backlogBytes = try Data(contentsOf: backlogURL)
        try await fixture.mount(fixture.unknownID)
        let target = try #require(fixture.editor.target)
        let controllerID = try #require(fixture.detailControllerID)
        let counterKey = "Onboarding_Default_detailOpenCount"

        for (width, textSize) in [(CGFloat(768), DynamicTypeSize.accessibility3), (CGFloat(360), .large)] {
            let beforeAppear = fixture.detailAppearances
            let beforeDisappear = fixture.detailDisappearances
            let beforeOther = fixture.otherTabAppearances
            let beforeCount = fixture.resources.defaults.integer(forKey: counterKey)
            fixture.tab = 1
            try await dataSafetyEventually("Der andere Tab muss den Detailhost tatsächlich verlassen haben.") {
                fixture.nativeSelectedTab == 1 && fixture.otherTabAppearances > beforeOther
                    && fixture.detailDisappearances > beforeDisappear && !fixture.isDetailVisible
            }
            fixture.width = width
            fixture.textSize = textSize
            fixture.tab = 0
            try await dataSafetyEventually("Der bestehende Detailhost muss tatsächlich wieder erscheinen.") {
                fixture.nativeSelectedTab == 0 && fixture.isDetailVisible
                    && fixture.detailAppearances > beforeAppear
                    && fixture.resources.defaults.integer(forKey: counterKey) > beforeCount
            }
            #expect(fixture.detailControllerID == controllerID)
            #expect(fixture.editor.target == target)
            #expect(fixture.store.movies == watched)
            #expect(fixture.store.backlogMovies == backlog)
            fixture.resources.persistence.flushPendingWritesForTesting()
            #expect(try Data(contentsOf: watchedURL) == watchedBytes)
            #expect(try Data(contentsOf: backlogURL) == backlogBytes)
            #expect(try fixture.store.movieDirtyJournal.entriesStrict(groupId: nil) == pending)
            #expect(fixture.store.pendingCloudChangesCount == 1)
            #expect(fixture.transport.calls == 0)
        }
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
