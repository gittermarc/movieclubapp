import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct ClubHomeThemeTests {
    private typealias Preset = DisplaySettings.AppearancePreset

    @Test func heroAndRemainingSlotsRespectTheChosenCardStyle() throws {
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            let context = AppearanceTestContext(display.preferredColorScheme ?? .light)
            let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
            let colors = ClubHomeColors(palette: palette, display: display, access: context.access)
            let hero = context.sample(colors.surface(emphasized: true))
            let background = context.sample(colors.canvas)
            let primary = try #require(palette.primaryAction)
            let edge = try #require(colors.edge(emphasized: true))
            if preset == .redCarpet {
                #expect(background.matches(0x1B0B14))
                #expect(hero.matches(0x4B1629))
                #expect(colors.surface(emphasized: false) == palette.card)
                #expect(colors.stageHighlight == palette.header)
                #expect(colors.heroHighlight != nil)
                #expect(context.sample(edge).matches(0x925A46))
                #expect(context.sample(primary.fill).matches(0xFFD383))
                #expect(context.sample(primary.foreground).matches(0x1B0B14))
            } else {
                #expect(background.matches(0xFFF3D6))
                #expect(hero.matches(0xFFF3D6))
                #expect(colors.surface(emphasized: false) == Color.clear)
                #expect(colors.edge(emphasized: false) == nil)
                #expect(colors.heroHighlight == nil && colors.stageHighlight == nil)
                #expect(context.sample(colors.date).matches(0xFFDFB4))
                #expect(context.sample(edge).matches(0x153FC4))
                #expect(context.sample(primary.fill).matches(0x153FC4))
                #expect(context.sample(primary.foreground).matches(0xFFFFFF))
            }

            display.cardStyle = colors.cards ? .plain : .cards
            let manual = ClubHomeColors(palette: palette, display: display, access: context.access)
            #expect(manual.surface(emphasized: false) == (colors.cards ? Color.clear : palette.card))
            #expect(display.surfaceStyle == preset.configuration.surfaceStyle)
            #expect(display.currentPreset == nil)
        }
    }

    @Test func cardInkDatesStatusAndControlsStayLegibleAcrossOverrides() throws {
        let display = DisplaySettings.transient()
        for preset in [Preset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let ctx = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        for accent in [preset.configuration.accentColor, .yellow, .blue] {
                            display.accentColor = accent
                            let palette = ctx.resolve(display.surfaceStyle, display, accent: .currentSetting)
                            let colors = ClubHomeColors(palette: palette, display: display, access: ctx.access)
                            if high || opaque {
                                #expect(colors.stageHighlight == nil && colors.heroHighlight == nil)
                            }
                            let hero = ctx.sample(colors.surface(emphasized: true))
                            #expect(hero.opacity == 1)
                            #expect(ctx.sample(palette.metadata).ratio(over: hero) >= 4.5)
                            #expect(ctx.sample(colors.dateInk).ratio(over: ctx.sample(colors.date)) >= 4.5)
                            if high || preset == .driveIn {
                                let edge = try #require(colors.edge(emphasized: true))
                                #expect(ctx.sample(edge).ratio(over: hero) >= 3)
                            }
                            let primary = try #require(palette.actionColors(.primary, enabled: true))
                            let secondary = try #require(palette.actionColors(.secondary, enabled: true))
                            for pair in [primary, secondary, colors.status] {
                                #expect(ctx.sample(pair.foreground).ratio(over: ctx.sample(pair.fill)) >= 4.5)
                            }
                        }
                    }
                }
            }
        }
    }

    @Test(arguments: [false, true])
    func establishedNightActionFollowsVisibleReadingOrder(hasFilm: Bool) throws {
        let data = ClubHomeTestFixture()
        var event = data.event(7, start: data.now.addingTimeInterval(-60)).planningEvent
        event.createdAt = data.now.addingTimeInterval(-600)
        event.updatedAt = event.createdAt
        if hasFilm {
            event.suggestedMovie = MovieNightMovieRef(movieId: data.uuid(8), title: "Lichtspiel",
                                                     year: "1998", posterPath: nil, tmdbId: nil)
        }
        let established = try SchedulingTestSupport.establish(event, operationID: data.uuid(9))
        let answer = try PlanningTestSupport.bound(.accepted, event: established)
        let input = data.input(events: [ClubHomeMovieNightInput(event: established)],
                               responses: [ClubHomeMovieNightResponseInput(response: answer)])
        let snapshot = ClubHomeSnapshotBuilder.build(input: input)
        let night = try #require(snapshot.nextMovieNight)
        let text = ClubHomeNightText(night: night, context: snapshot.context, calendar: data.calendar,
                                     locale: Locale(identifier: "de_DE"), timeZone: data.calendar.timeZone)
        let when = night.clubDateText(calendar: data.calendar, locale: text.locale, timeZone: text.timeZone)
        let notice = try #require(night.timing.notice)
        let film = hasFilm ? "Lichtspiel. Euer Filmvorschlag. 1998." : "Der Film ist noch offen."
        let expected = "Heute. Festgelegt. \(film) \(when). \(notice) Festgelegt von Marc. "
            + "\(night.clubAcceptanceText). Du hast zugesagt. Filmabend öffnen"
        #expect(text.actionLabel == expected)
    }

    @Test func combinedActionUsesTheActualStartAnswerAndMissingSuggestion() throws {
        let data = ClubHomeTestFixture()
        let event = data.event(7, start: data.now.addingTimeInterval(-60), status: .scheduled)
        let input = data.input(events: [event], responses: [data.response(event: event, decision: .accepted)])
        let snapshot = ClubHomeSnapshotBuilder.build(input: input)
        let night = try #require(snapshot.nextMovieNight)
        let text = ClubHomeNightText(night: night, context: snapshot.context, calendar: data.calendar,
                                     locale: Locale(identifier: "de_DE"), timeZone: data.calendar.timeZone)
        let notice = try #require(night.timing.notice)
        #expect(text.heading == "Heute")
        #expect(text.responseSymbol == "checkmark.circle")
        #expect(text.actionLabel.hasSuffix("Du hast zugesagt. Filmabend öffnen"))
        #expect(!text.actionLabel.contains(".."))
        let when = night.clubDateText(calendar: data.calendar, locale: text.locale, timeZone: text.timeZone)
        for part in ["Heute", night.clubStatusText, "Der Film ist noch offen.", when, notice,
                     "1 dabei", "Du hast zugesagt.", "Filmabend öffnen"] {
            #expect(text.actionLabel.contains(part))
        }
        let missing = data.context(userGroup: "andere-gruppe")
        let incomplete = ClubHomeNightText(night: night, context: missing, calendar: data.calendar,
                                           locale: text.locale, timeZone: text.timeZone)
        #expect(!incomplete.acceptance.contains("1 dabei"))
    }
}
