#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewHostingTests {
    private typealias Part = YearInReviewLayoutPart

    @Test(arguments: [280, 320, 768, 1024])
    func creditPortraitsRolesAndEveryFilmPageRemainReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let story = YearInReviewHostingStory(window: window, width: width)
        try await story.checkCreditLayouts()
        #expect(window.verifiedLayoutCount == 96)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func reportsComparisonsEmptyAndUnavailablePagesScrollInBothPerspectives(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let member = YearInReviewHistory.a
        let profile = YearInReviewProfile(id: member.id, name: member.name)
        for empty in [false, true] {
            let fixture = try YearInReviewCardFixture(empty ? [] : YearInReviewHistory.watched)
            let own = try fixture.personal()
            try #require(fixture.club.comparison != nil && own.comparison != nil)
            for personal in [false, true] {
                var actions: [Part] = [.club, .personal, .year]
                var values: [Part] = [.profile, .films, .selected, .previous, .filmChange, .averageChange]
                if empty {
                    values.append(.empty)
                } else {
                    actions += [.openCard, .storyStart, .storyNumbers]
                }
                let name = "Bericht · persönlich \(personal) · leer \(empty)"
                try await window.check(name, actions: actions, texts: values,
                                       initialAtStandardSize: [.year, .profile, .films]) {
                    YearInReviewContentView(
                        phase: .ready(fixture.club), onSelect: { _ in }, onRetry: {}, profile: profile,
                        personal: personal ? own : nil, isPersonalRequested: personal,
                        onPerspective: { _ in }, onOpenCard: {}, onStartStory: {}, onShowNumbers: {}
                    )
                }
            }
        }
        try await window.check("Laden", actions: [], texts: [.loading]) {
            status(.loading)
        }
        try await window.check("Lesefehler", actions: [.retry], texts: [.unavailable]) {
            status(.unavailable)
        }
        #expect(window.verifiedLayoutCount == 96)
    }

    private func status(_ phase: YearInReviewPhase) -> YearInReviewContentView {
        YearInReviewContentView(phase: phase, onSelect: { _ in }, onRetry: {}, profile: nil,
                                personal: nil, isPersonalRequested: false, onPerspective: { _ in },
                                onStartStory: {}, onShowNumbers: {})
    }

    @Test(arguments: [280, 320, 768, 1024])
    func clubWithoutProfileShortStoryAndPendingPersonalReport(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = nil
        let unrated = try #require(setup.movies.movies.first { $0.id == YearInReviewHistory.id(15) })
        setup.movies.movies = [unrated]
        let model = setup.owner()
        defer { model.close() }
        model.start()
        let snapshot = try await model.finishedSnapshot()
        try #require(model.profile == nil && snapshot.report.totals.filmCount == 1)
        let reel = try #require(model.entryReel)
        try #require(reel.films.count == 1)
        try await window.check("Club ohne Profil", actions: [.year, .openCard, .storyStart, .storyNumbers],
                               texts: [.films, .storyMontage, .selected, .previous, .filmChange, .averageChange],
                               initialAtStandardSize: [.year, .films]) {
            YearInReviewContentView(phase: .ready(snapshot), onSelect: { _ in }, onRetry: {}, profile: nil,
                                    personal: nil, isPersonalRequested: false, onPerspective: { _ in },
                                    onOpenCard: {}, onStartStory: {}, onShowNumbers: {})
                .environment(\.yearInReviewEntryReel, reel)
        }
        let member = YearInReviewHistory.a
        let profile = YearInReviewProfile(id: member.id, name: member.name)
        try await window.check("Persönliche Berechnung", actions: [.club, .personal, .year],
                               texts: [.profile, .loading], initialAtStandardSize: [.year, .profile]) {
            YearInReviewContentView(phase: .ready(snapshot), onSelect: { _ in }, onRetry: {}, profile: profile,
                                    personal: nil, isPersonalRequested: true, onPerspective: { _ in },
                                    onOpenCard: {}, onStartStory: {}, onShowNumbers: {})
        }
        let story = YearInReviewHostingStory(window: window, width: width)
        try await story.check(model, scenes: [.opening, .calendar, .finale], perspective: .club,
                              canChange: false, calendar: .init(months: [8], month: 8, count: 1))
        #expect(window.verifiedLayoutCount == 96)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func storyAndChaptersRemainReachableInBothPerspectives(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        fixture.submit(try fixture.request())
        let opening = try #require(fixture.shell.yearInReviewOpening)
        let started = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(started)
        _ = try await model.finishedSnapshot()
        let story = YearInReviewHostingStory(window: window, width: width)
        for perspective in [YearInReviewPerspective.club, .personal] {
            if perspective == .personal { try await model.openPersonalYear() }
            let months = perspective == .club ? [1, 3, 8] : [1, 3]
            let scenes: [YearInReviewStoryScene] = perspective == .club
                ? [.opening, .calendar, .quiz, .genres, .award, .finale]
                : [.opening, .calendar, .memory, .twin, .personalAward, .finale]
            try await story.check(model, scenes: scenes, perspective: perspective,
                                  canChange: true, calendar: .init(months: months, month: 3, count: 3))
        }
        #expect(window.verifiedLayoutCount == 224)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func personalGradesNamesAndAwardsStayReadableAndReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let story = YearInReviewHostingStory(window: window, width: width)
        try await story.checkPersonalLayouts()
        #expect(window.verifiedLayoutCount == 112)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func clubQuestionsRevealsAndTiedExamplesRemainReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let story = YearInReviewHostingStory(window: window, width: width)
        try await story.checkQuizLayouts()
        try await story.checkTiedExamples()
        #expect(window.verifiedLayoutCount == 128)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func posterActionsAndAllCalendarPagesRemainReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let story = YearInReviewHostingStory(window: window, width: width)
        try await story.checkPosterAndCalendarLayouts()
        #expect(window.verifiedLayoutCount == 144)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func choicesCancellationRetryAndTitleCorrectionStayReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let fixture = try YearInReviewCardFixture()
        let editors = try [fixture.clubEditor(), fixture.ownEditor()]
        let options: [Part] = [.close, .option(.month), .option(.genre), .option(.average), .option(.title),
                               .previewAction("cover"), .geometryChoice("card"), .geometryChoice("story")]
        let cases: [(YearInReviewPreviewState, String, Bool, [Part], [Part])] = [
            (.idle, "Auswahl", true, [.previewAction("preview")], []),
            (.rendering, "Abbruch", true, [.previewAction("cancel")], []),
            (.failed(.unavailable), "Neuversuch", true, [.previewAction("preview")], [.previewError]),
            (.failed(.titleTooLong), "Korrektur", true, [.previewAction("removeTitle"), .previewAction("preview")],
             [.previewError]),
            (.failed(.coverUnavailable), "Bild fehlt", true, [.previewAction("preview")], [.previewError]),
            (.failed(.coverUnavailable), "Widerruf", false, [.previewAction("cinema")], [.previewError])
        ]
        for var editor in editors {
            editor.set(.title, enabled: true)
            try #require(editor.isSelected(.title))
            for (state, name, allowed, buttons, messages) in cases {
                let cover = YearInReviewCoverControl(selected: true, available: allowed, set: { _ in })
                for geometry in [YearInReviewCardGeometry.card, .story] {
                    let controls = YearInReviewPreviewControls(state: state, generate: {}, discard: {}, cover: cover,
                                                               geometry: geometry, setGeometry: { _ in })
                    try await window.check("\(editor.perspective) · \(geometry) · \(name)", actions: options + buttons,
                                           texts: messages + [.coverHint, .readback]) {
                        YearInReviewCardEditorView(editor: editor, preview: controls,
                                                   onToggle: { _, _ in }, onClose: {})
                    }
                }
            }
        }
        #expect(window.verifiedLayoutCount == 384)
    }

    @Test(arguments: [280, 320, 768, 1024])
    func approvedImageReadbackShareAndFailureRemainReachable(width: Int) async throws {
        let window = try YearInReviewHostingWindow(width: width)
        defer { window.close() }
        let fixture = try YearInReviewEntryFixture()
        defer { fixture.cleanup() }
        try await fixture.stores.prepare()
        fixture.submit(try fixture.request())
        let opening = try #require(fixture.shell.yearInReviewOpening)
        let started = opening.start(movies: fixture.stores.movies, users: fixture.stores.users, clock: fixture.clock)
        let model = try #require(started)
        _ = try await model.finishedSnapshot()
        let route = YearInReviewShareRoute(navigation: fixture.shell, opening: opening, handoff: fixture.coordinator)
        for perspective in [YearInReviewPerspective.club, .personal] {
            if perspective == .personal { try await model.openPersonalYear() }
            for geometry in [YearInReviewCardGeometry.card, .story] {
                let card = try model.chooseHistoryCardExtras(perspective)
                try #require(model.cardGeometry == .card)
                if geometry == .story { model.setCardGeometry(.story, cardID: card) }
                model.expectIdlePreview()
                let image = try await model.generateTestPreview(cardID: card)
                try #require(image.geometry == geometry)
                let editor = try #require(model.cardEditor)
                let controls = model.previewControls(cardID: card)
                let action = try #require(controls.sharing)
                let belongsToOpening = route.owns(action.session, in: fixture.coordinator)
                try #require(belongsToOpening)
                for failure in [false, true] {
                    if failure {
                        // A missing anchor must fail locally before a provider or a sheet exists.
                        action.session.start(action.ticket, anchor: nil, handoff: fixture.coordinator,
                                             presenter: .localReceiver)
                    }
                    try #require(action.session.failed == failure)
                    let parts: [Part] = failure ? [.image, .shareError, .readback] : [.image, .readback]
                    try await window.check("\(perspective) · \(geometry) · Freigabefehler \(failure)",
                                           actions: [.previewAction("edit"), .previewAction("share"), .close],
                                           texts: parts + [.previewMotif, .previewGeometry], previewGeometry: geometry) {
                        YearInReviewCardEditorView(editor: editor, preview: controls, onToggle: { _, _ in }, onClose: {})
                            .environment(\.appRatingHandoff, fixture.coordinator)
                            .environment(\.yearInReviewShareRoute, route)
                            .environment(\.yearInReviewSharePresenter, .localReceiver)
                    }
                    #expect(model.cardPreview.result === image)
                    #expect(fixture.coordinator.activeSessionID == nil)
                    #expect(!action.session.locallyChecked)
                }
                model.closeCard(cardID: card)
            }
        }
        #expect(window.verifiedLayoutCount == 128)
    }
}
#endif
