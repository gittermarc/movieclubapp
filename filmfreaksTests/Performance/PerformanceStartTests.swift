#if DEBUG
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct PerformanceStartTests {
    @Test func releaseIsRecordedOnceAtAnimationCompletion() {
        let animation = AppStartupPresentationTestAnimation()
        let presentation = animation.makePresentation()
        let readings = PerformanceReadings()
        var releases = 0
        presentation.didReleaseForMeasurement = {
            releases += 1
            readings.milestone("releaseMS")
        }
        presentation.shellDidMount(windowID: UUID(), reduceMotion: false)
        #expect(presentation.opacity == 0)
        #expect(readings.values["releaseMS"] == nil)
        animation.complete()
        let first = readings.values["releaseMS"]
        #expect(first != nil)
        animation.complete()
        #expect(releases == 1)
        #expect(readings.values["releaseMS"] == first)
    }

    @Test func onlyCurrentAppliedClubProjectionCounts() async {
        let model = AppShellUITestClubData.makeModel(measuring: true)
        defer { model.stop() }
        let write = MovieRatingWriteContext(groupId: "club", activationID: UUID())
        let members = PerformanceCollection.members
        let personal = ContentPersonalRatingContext(groupId: "club", userGroupId: "club",
            selectedUser: members[0], members: members, writeContext: write)
        let context = ClubHomeContext(writeContext: write, personalRatingContext: personal)
        let calendar = AppShellUITestClubData.calendar
        let movies = PerformanceCollection.movies(indices: 0..<80, groupID: "club", watched: true)
        func input(_ movies: [Movie]) -> ClubHomeSnapshotInput {
            ClubHomeSnapshotInput(context: context, movies: movies, events: [], responses: [],
                goalsByYear: [:], now: AppShellUITestClubData.now,
                calendar: calendar, timeZone: calendar.timeZone)
        }
        var counts: [Int] = []
        model.didPublishForMeasurement = { [weak model] result in
            if model?.snapshot?.context == result.context {
                counts.append(result.watchedMovieCount)
            }
        }
        let old = model.update(input([]))
        let current = model.update(input(movies))
        #expect(counts.isEmpty)
        await old.value
        await current.value
        #expect(counts == [80])
        #expect(model.snapshot?.undatedMovieCount == 16)
        #expect(model.snapshot?.context.hasPersonalContext == true)
    }
}
#endif
