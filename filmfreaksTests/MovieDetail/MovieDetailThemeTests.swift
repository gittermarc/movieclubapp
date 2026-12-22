import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieDetailThemeTests {
    @Test func artworkIsIndependentOfTheOpaqueTitleAndMetadataColors() {
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        for plain in [false, true] {
                            let colors = MovieDetailColors(palette: palette.shellSurface, plain: plain)
                            let plate = context.sample(colors.heroPlate)
                            #expect(plate.opacity == 1)
                            for ink in [colors.heroTitle, colors.heroNote, colors.heroRating] {
                                #expect(context.sample(ink).ratio(over: plate) >= 4.5)
                            }
                            let overlay = context.sample(colors.scrim(opaque: opaque, high: high))
                            #expect(overlay.opacity == 0)
                            let surface = colors.surface(inset: false, standard: .clear)
                            #expect(surface == (plain ? Color.clear : palette.card))
                            let inner = colors.surface(inset: true, standard: .clear)
                            #expect(inner == (plain ? palette.card : palette.inset))
                            for fill in [plain ? palette.canvas : surface, inner, palette.softAccent, palette.header] {
                                let base = context.sample(fill)
                                #expect(context.sample(colors.text).ratio(over: base) >= 4.5)
                                #expect(context.sample(colors.metadata).ratio(over: base) >= 4.5)
                                #expect(context.sample(palette.controlOutline).ratio(over: base) >= 3)
                            }
                        }
                    }
                }
            }
        }
    }

    @Test func systemWhiteOnTheBrightestBackdropMeetsTheContrastFloor() {
        let colors = MovieDetailColors(palette: nil, plain: false)
        for scheme in [ColorScheme.light, .dark] {
            let context = AppearanceTestContext(scheme)
            #expect(context.sample(colors.heroTitle).matches(0xFFFFFF))
            for high in [false, true] {
                for opaque in [false, true] {
                    let scrim = context.sample(colors.scrim(opaque: opaque, high: high))
                    #expect(scrim.bytes == [0, 0, 0])
                    // Worst case for a neutral black scrim on white in linear light.
                    let contrast = 1.05 / (1 - scrim.opacity + 0.05)
                    #expect(contrast >= (high ? 7 : 4.5))
                    if opaque { #expect(scrim.opacity == 1) }
                }
            }
        }
    }

    @Test func largeTypeWithoutPosterOrBackdropFitsNarrowAndWideLayouts() {
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for width in [CGFloat(320), 768] {
                func height(_ size: DynamicTypeSize) -> CGFloat {
                    let page = MovieMetadataHeroHeaderView(
                        posterURL: nil, backdropURL: nil, posterFallbackBackgroundURL: nil,
                        title: "Die außergewöhnlich lange Reise durch die nächtlichen Straßen einer vergessenen Stadt",
                        yearText: "2025", tmdbRating: 7.6, groupRating: 8.3,
                        runtimeText: "157 Minuten", certificationText: "Freigegeben ab 12 Jahren")
                        .modifier(MovieDetailAppearance())
                        .environmentObject(display)
                        .environment(\.colorScheme, display.preferredColorScheme ?? .light)
                        .environment(\.dynamicTypeSize, size)
                        .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                            reduceMotion: true, reduceTransparency: true, increasedContrast: true))
                    let host = UIHostingController(rootView: page)
                    let result = host.sizeThatFits(in: CGSize(width: width, height: 20_000))
                    #expect(result.width <= width + 1 && result.width > 0)
                    #expect(result.height.isFinite && result.height < 20_000)
                    return result.height
                }
                let normal = height(.large)
                let accessible = height(.accessibility5)
                #expect(accessible > normal)
            }
        }
    }
}
