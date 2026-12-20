#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewMeasurementTests {
    private let session = "d1f6c55c-0001-4bbb-a001-82bd9c3dca55"
    private let run = "A827B588-F123-4A32-9DA6-971800001001"
    private let simulator = "260251B9-4281-4C12-9D87-DB9FDF908581"

    private func flags(_ phase: String = "measure", count: String = "100") -> [String] {
        ["-app-shell-ui-test", "-tmc-year-review-measure", phase, "-tmc-size", count,
         "-tmc-year-review-run", run, "-tmc-year-review-simulator", simulator]
    }

    private func command(_ arguments: [String], id: String? = nil) throws -> YearReviewMeasurementCommand {
        try YearReviewMeasurementCommand(arguments: arguments, session: id ?? session,
                                         simulatorID: simulator, sizes: PerformanceCollection.sizes)
    }

    @Test func receiptBindsEveryPhaseToOneRunSizeSessionAndSimulator() throws {
        let start = try command(flags("prepare"))
        let sample = try command(flags())
        let cleanup = try command(flags("cleanup"))
        #expect(start.receipt == sample.receipt && cleanup.receipt == sample.receipt)
        #expect(start.phase == .prepare && sample.phase == .measure && cleanup.phase == .cleanup)
        let changed = try command(flags(count: "1000"))
        let other = try command(flags(), id: "d1f6c55c-0002-4bbb-a001-82bd9c3dca55")
        let large = try command(flags(count: "5000"))
        #expect(changed.receipt != sample.receipt && large.receipt != changed.receipt)
        #expect(other.receipt != sample.receipt)
    }

    @Test func conflictingIncompleteOrMisroutedCommandsDoNotGrantAccess() {
        let valid = flags()
        let invalid = [
            flags("disk"), flags(count: "10000"), flags(count: "0100"), Array(valid.dropFirst()),
            Array(valid.dropLast()), valid + ["-tmc-size", "100"], valid + ["-tmc-performance", "run"],
            valid + ["-tmc-discovery-measure", "empty"], valid + ["-shell-ui-year-in-review"],
            valid + ["-app-shell-ui-test"], valid.map { $0 == simulator ? run : $0 },
            valid.map { $0 == run ? simulator : $0 }, valid.map { $0 == run ? "bad" : $0 }
        ]
        for arguments in invalid {
            let refused = (try? command(arguments)) == nil
            #expect(refused)
        }
        let reused = try? command(valid, id: run.lowercased())
        let malformed = try? command(valid, id: "session")
        #expect(reused == nil && malformed == nil)
    }

    /// No measurement or launch here. The small, unchanged v1 recipe alone
    /// provides a fixed reference for the non-applicable year transition.
    @Test func smallCollectionHasOneYearAndNoMappableGenres() throws {
        let rig = try YearInReviewStoreSetup()
        defer { rig.fixture.cleanup() }
        let group = try #require(rig.movies.currentGroupId)
        let utc = try #require(TimeZone(secondsFromGMT: 0))
        let calendar = YearInReviewCalendar(now: Date(timeIntervalSince1970: 1_918_555_200),
                                            timeZone: utc, locale: Locale(identifier: "de_DE"))
        rig.users.users = PerformanceCollection.members
        rig.movies.movies = PerformanceCollection.movies(indices: 0..<80, groupID: group, watched: true)
        rig.movies.backlogMovies = PerformanceCollection.movies(indices: 80..<100, groupID: group, watched: false)
        let source = try #require(rig.capture())
        let index = source.index(calendar: calendar)
        #expect(index.availableYears == [2030])
        #expect(index.selection(for: 2029) == nil)
        #expect(index.undatedFilmIDs.count == 16 && index.futureFilmIDs.isEmpty)
        let selected = try #require(index.selection(for: 2030))
        #expect(selected.previous.filmIDs.isEmpty)
        #expect(selected.selected.byMember[PerformanceCollection.members[0].id]?.count == 32)
        #expect(selected.selected.byMember[PerformanceCollection.members[4].id]?.count == 29)
        let report = try #require(YearInReviewClubCalculator.calculate(index: index, year: 2030))
        #expect(report.totals.filmCount == 64 && report.totals.filmsWithContributions == 54)
        #expect(report.totals.contributionCount == 186 && report.totals.numericCount == 150)
        #expect(report.genres.coveredFilmCount == 0 && report.genres.frequencies.isEmpty)
    }
}
#endif
