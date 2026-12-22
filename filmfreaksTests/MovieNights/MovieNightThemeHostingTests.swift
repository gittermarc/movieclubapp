#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightThemeHostingTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func agendaAndUnavailableFilmChoiceFitAtMaximumText() throws {
        try requireIsolation()
        let display = DisplaySettings.transient()
        let event = CompletionTestData.event()
        let date = event.proposedStart
        let month = MovieNightCalendarMonthPresentation(monthAnchor: date, events: [])
        let ref = MovieNightMovieRef(movieId: UUID(), title: "Ein sehr langer Titel für die Abstimmung im Club",
                                     year: "2026", posterPath: nil, tmdbId: nil)
        let row = MovieNightFilmPollCandidateRow(ref: ref, availability: .removed)
        let page = VStack(alignment: .leading) {
            MovieNightCalendarAgendaView(month: month, selectedDay: .constant(date))
            ParticipantStatusPill(name: "Ein vollständiger langer Mitgliedsname", status: .needsAnswer)
            MovieNightFilmPollCandidateLabel(row: row, selected: true).disabled(true)
        }
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            check(page, display: display)
        }
        #expect(month.events(on: date).isEmpty)
        #expect(row.unavailableReason != nil)
    }

    @Test func winnerAndPausedReminderDoNotTriggerActionsDuringLayout() throws {
        try requireIsolation()
        let display = DisplaySettings.transient()
        let event = MovieNightReminderPlannerTestSupport.event()
        let choice = MovieNightReminderPlannerTestSupport.choice(event)
        let status = MovieNightReminderStatus(kind: .deferred, title: "Kapazität zurückgestellt",
            detail: "Der Wunsch bleibt gespeichert und wird beim nächsten Abgleich erneut berücksichtigt.",
            systemImage: "tray.full")
        let row = MovieNightReminderRow(choice: choice, status: status)
        let film = Movie(title: "Ein langer Abend im Kino am See", year: "2026")
        let page = VStack(alignment: .leading) {
            MovieRouletteResultCard(candidate: MovieRouletteCandidate(movie: film), sourceTitle: "Backlog",
                message: "Dieser Film wurde ausgelost.",
                onSuggestMovieNight: { Issue.record("Kein automatischer Vorschlag") },
                onSpinAgain: { Issue.record("Keine zweite Auslosung") },
                onRemoveWinnerAndSpinAgain: nil)
            MovieNightReminderOverviewRow(row: row, canOpen: false) {
                Issue.record("Gesperrter Wunsch wurde geöffnet")
            }
        }
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            check(page, display: display)
        }
    }

    @Test func oneOpenPageKeepsDayDraftAndIdentityWithoutWriting() async throws {
        try requireIsolation()
        let fixture = try CompletionWorkflowFixture()
        do {
            try await fixture.seed()
            try await checkMountedPage(fixture)
        } catch {
            await fixture.cleanup()
            throw error
        }
        await fixture.cleanup()
    }

    private func checkMountedPage(_ fixture: CompletionWorkflowFixture) async throws {
        let form = try MovieNightCompletionFormModel(event: fixture.event, coordinator: fixture.coordinator)
        form.edit { $0.location = "Freilichtkino" }
        let draft = form.draft
        let display = DisplaySettings.transient()
        display.applyPreset(.redCarpet)
        let sink = AppearanceHostProbe()
        let day = fixture.event.proposedStart
        let month = MovieNightCalendarMonthPresentation(monthAnchor: day, events: [fixture.event])
        let selected = Binding<Date>(get: { day }, set: { _ in Issue.record("Unbeabsichtigte Tageswahl") })
        let page = ScrollView {
            VStack {
                AppearanceHostedPage(sink: sink).movieNightInsetSurface()
                MovieNightCalendarDayPicker(month: month, selectedDay: selected)
                MovieNightCompletionFieldsView(model: form).disabled(true)
            }
        }
        .movieNightPage(display)
        .environmentObject(display)
        .environmentObject(fixture.movies!)
        .environment(\.colorScheme, .dark)
        .environment(\.cachedImageClient, offlineClient)
        let window = try sink.mount(page)
        defer { sink.close(window) }
        try await dataSafetyEventually("Die lokale Seite muss Bordeaux anzeigen.") {
            sink.sample?.canvas == [27, 11, 20] && sink.sample?.hasRoot == true
        }
        let first = try #require(sink.sample)
        display.applyPreset(.driveIn)
        try await dataSafetyEventually("Die lokale dunkle Umgebung muss Kobalt auflösen.") {
            sink.sample?.canvas == [9, 22, 50]
        }
        #expect(sink.sample?.identity == first.identity)
        display.applyPreset(.redCarpet)
        try await dataSafetyEventually("Der ursprüngliche Entwurf bleibt montiert.") { sink.sample == first }
        #expect(form.draft == draft)
        let entries = try fixture.journal.entries()
        #expect(entries.isEmpty)
        #expect(fixture.control.reached.isEmpty && fixture.movieTransport.batches.isEmpty)
        #expect(fixture.movies.movies == [fixture.watched] && fixture.movies.backlogMovies == [fixture.backlog])
        #expect(display.defaults == nil)
    }

    private var offlineClient: CachedImageClient {
        CachedImageClient(load: { _, _ in throw URLError(.notConnectedToInternet) })
    }

    private func requireIsolation() throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
    }

    private func check<V: View>(_ page: V, display: DisplaySettings) {
        for width in [CGFloat(288), 720] {
            var normal: CGFloat = 0
            for large in [false, true] {
                let access = MovieDetailAccessibilitySettings(reduceMotion: true,
                    reduceTransparency: large, increasedContrast: large)
                let host = UIHostingController(rootView: page.movieNightPage(display)
                    .environmentObject(display)
                    .environment(\.locale, Locale(identifier: "de_DE"))
                    .environment(\.cachedImageClient, offlineClient)
                    .environment(\.movieDetailAccessibilityOverride, access)
                    .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                    .dynamicTypeSize(large ? .accessibility5 : .large)
                    .fontDesign(display.preferredFontDesign))
                let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
                #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
                #expect(size.height.isFinite && size.height >= 44 && size.height < 100_000)
                if large { #expect(size.height > normal) }
                else { normal = size.height }
            }
        }
    }
}
#endif
