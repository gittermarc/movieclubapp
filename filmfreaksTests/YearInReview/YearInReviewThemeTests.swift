#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct YearInReviewThemeTests {
    @Test func reportsAndStoryKeepTheirGenerationAndSelection() async throws {
        try await withOpening { model, host in
            let club = try #require(model.snapshot)
            let profile = try #require(model.profile)
            try await host.change(to: .driveIn, showing: .year)
            #expect(model.snapshot == club && model.profile == profile)
            let personal = try await model.openPersonalYear()
            let generation = model.generation
            try await host.change(to: .redCarpet, showing: .personalMonth(9))
            #expect(model.generation == generation && model.personal == personal)
            model.startStory(generation: generation)
            let page = try #require(model.storyPage)
            try await host.change(to: .driveIn, showing: .storyClose)
            #expect(model.storyPage?.token == page.token)
            #expect(model.storyPage?.scene == page.scene && model.perspective == .personal)
            model.sendStory(.close, token: page.token)
            try await host.change(to: .redCarpet, showing: .year)
            #expect(model.storyPage == nil && model.personal == personal)
            #expect(host.work.personal.value == 1)
        }
    }

    @Test func clubTicketRetainsItsIllustrationAndOriginalBytes() async throws {
        try await checkTicket(.club, geometry: .card)
    }

    @Test func personalStoryFormatKeepsItsOwnRasterAndReadback() async throws {
        try await checkTicket(.personal, geometry: .story)
    }

    private func checkTicket(_ perspective: YearInReviewPerspective, geometry: YearInReviewCardGeometry) async throws {
        try await withOpening(textSize: geometry == .story ? .accessibility5 : .large) { model, host in
            if perspective == .personal { try await model.openPersonalYear() }
            let render = YearInReviewPreviewProbe()
            render.gate.release()
            model.configurePreview(render.renderer)
            let id = try model.chooseHistoryCardExtras(perspective)
            model.setCardGeometry(geometry, cardID: id)
            let editor = try #require(model.cardEditor)
            try await host.change(to: .driveIn, showing: .geometryChoice(geometry.rawValue))
            let choice = try #require(host.frames.latest[.geometryChoice(geometry.rawValue)])
            #expect(choice.height >= 44 && choice.width >= 44)
            #expect(model.cardEditor == editor && model.cardGeometry == geometry)
            #expect(render.inputs.isEmpty)
            let picture = try await model.generateTestPreview(cardID: id)
            let control = model.cardSession.preview.controlID
            let share = try #require(model.previewControls(cardID: id).sharing)
            #expect(!picture.hasCover && picture.geometry == geometry)
            #expect(picture.image.width == 1080 && picture.image.height == (geometry == .card ? 1350 : 1920))
            #expect(picture.text == YearInReviewCardText.plainText(for: editor.content))
            for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
                try await host.change(to: preset, showing: .image)
                let image = try #require(host.frames.latest[.image])
                let ratio: CGFloat = geometry == .card ? 4.0 / 5.0 : 9.0 / 16.0
                #expect(abs(image.height * ratio - image.width) <= 1)
                let retained = try #require(model.cardPreview.result)
                #expect(retained === picture && retained.image === picture.image)
                #expect(retained.png == render.lastPNG && retained.text == picture.text)
                #expect(model.cardSession.preview.controlID == control)
                #expect(share.ticket.current(in: share.session) === retained)
                #expect(render.inputs == [editor.content] && render.geometries == [geometry])
                #expect(model.cardEditor == editor && model.cardID == id)
                #expect(host.work.personal.value == (perspective == .personal ? 1 : 0))
            }
        }
    }

    private func withOpening(
        textSize: DynamicTypeSize = .large,
        _ exercise: @MainActor (YearInReviewModel, YearThemeHost) async throws -> Void
    ) async throws {
        let setup = try YearInReviewModelSetup()
        defer { setup.rig.fixture.cleanup() }
        setup.users.selectedUser = YearInReviewHistory.a
        let opening = YearInReviewOpening(id: UUID(), context: setup.movies.ratingWriteContext)
        defer { opening.close() }
        let clock = YearInReviewClock {
            YearInReviewMoment(now: setup.now, timeZone: setup.zone, locale: Locale(identifier: "de_DE"))
        }
        let host = YearThemeHost()
        let model = try #require(opening.start(movies: setup.movies, users: setup.users,
                                              clock: clock, work: host.work.work()))
        _ = try await model.finishedSnapshot()
        host.display.applyPreset(.redCarpet)
        let sink = YearInReviewGeometrySink { role, id, rect in host.frames.record(role, instance: id, frame: rect) }
        let page = YearInReviewDestination(opening: opening, clock: clock)
            .environmentObject(setup.movies)
            .environmentObject(setup.users)
            .environment(\.yearInReviewGeometry, sink)
            .environment(\.dynamicTypeSize, textSize)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
            .background { AppearanceHostedPage(sink: host.probe).hidden() }
            .movieClubAppearance(host.display)
        let window = try SettledHostingWindow(rootView: page, viewport: CGSize(width: 320, height: 760))
        defer { window.close() }
        try await window.show()
        try await dataSafetyEventually("Der Jahresbericht muss im Testfenster erscheinen.") {
            host.frames.latest[.films]?.isEmpty == false && host.probe.sample?.hasRoot == true
        }
        try await exercise(model, host)
        #expect(window.appearances == 1 && window.departures == 0)
        #expect(opening.model === model)
        #expect(host.work.shared.indexes.value == 1 && host.work.shared.reports.value == 1)
    }
}

@MainActor
private final class YearThemeHost {
    let display = DisplaySettings.transient()
    let frames = YearInReviewHostingFrames()
    let probe = AppearanceHostProbe()
    let work = YearInReviewProfileProbe()

    func change(to preset: DisplaySettings.AppearancePreset, showing role: YearInReviewLayoutPart) async throws {
        try await dataSafetyEventually("Die Ansicht muss vor dem Wechsel montiert sein.") {
            self.frames.latest[role]?.isEmpty == false
        }
        let before = try #require(probe.sample)
        display.applyPreset(preset)
        try await dataSafetyEventually("Die Farben müssen sich am selben Host ändern.") {
            self.probe.sample?.canvas != before.canvas && self.frames.latest[role]?.isEmpty == false
        }
        #expect(probe.sample?.identity == before.identity)
    }
}
#endif
