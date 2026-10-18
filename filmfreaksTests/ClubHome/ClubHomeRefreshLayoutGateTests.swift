import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeRefreshLayoutGateTests {
    @Test func resizingRetainsValidContentDuringARefreshAndCannotBypassTheLiveContextGate() async throws {
        let fixture = ClubHomeTestFixture()
        let first = fixture.context()
        var current = first
        let gate = SnapshotBuildTestGate()
        defer { gate.release() }
        let model = ClubHomeModel(now: { fixture.now }, calendar: { fixture.calendar },
            timeZone: { fixture.calendar.timeZone }, builder: { input in
            if input.sourceState.isLoading { await gate.wait() }
            return ClubHomeSnapshotBuilder.build(input: input)
        })
        defer { model.stop() }
        model.contextProvider = { current }
        let movie = fixture.movie(1, title: "Verfügbarer eigener Film", watched: fixture.now)
        await model.update(fixture.input(movies: [movie], events: [fixture.event(1)], context: first)).value
        #expect(model.snapshot?.missingRatingMovieIDs == [movie.id])
        let old = model.update(ClubHomeSnapshotInput(context: first, movies: [movie],
            events: [fixture.event(1)], responses: [], goalsByYear: [:],
            sourceState: ClubHomeSourceState(isLoading: true),
            now: fixture.now, calendar: fixture.calendar, timeZone: fixture.calendar.timeZone))
        try await dataSafetyEventually("The same-context refresh must be held before resizing.") { gate.isHolding }

        let suite = "club-refresh-layout-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let display = DisplaySettings(defaults: defaults)
        let snapshot = try #require(model.snapshot)
        let host = UIHostingController(rootView: ClubHomeDashboardView(snapshot: snapshot, onMembers: {})
            .environmentObject(display)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in
                Issue.record("An absent poster must never load an image.")
                throw URLError(.badURL)
            })))
        for width in [CGFloat(1_040), 320, 720, 1_040] {
            let size = host.sizeThatFits(in: CGSize(width: width, height: 30_000))
            #expect(size.height.isFinite && size.height > 0)
            #expect(model.snapshot?.context == first)
            #expect(model.snapshot?.missingRatingMovieIDs == [movie.id])
        }

        current = fixture.context(selected: User(name: "Neues Profil"))
        #expect(model.snapshot == nil)
        gate.release()
        await old.value
        #expect(model.snapshot == nil)
        #expect(movie.ratings.isEmpty)
    }
}
