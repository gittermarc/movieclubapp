#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct YearInReviewStoryContrastTests {
    /// Resolve the actual SwiftUI palette. This covers solid backgrounds
    /// and button fills. Photo overlays need their separate visual review.
    @Test func textAndButtonColorsRemainDistinctOnTheSolidStageSurfaces() throws {
        typealias Style = YearInReviewStoryStyle
        typealias Ink = YearInReviewClubInk
        let surfaces = [Style.midnight, Style.navy, Ink.claret, Ink.plum, Ink.petrol, Ink.amber]
        let text = [Style.cream, Style(personal: false).accent, Style(personal: true).accent,
                    Ink.gold, Ink.mint]
        for scheme in [ColorScheme.light, .dark] {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            for background in surfaces {
                let base = try luminance(background, in: environment)
                for foreground in text {
                    let light = try luminance(foreground, in: environment)
                    let ratio = (light + 0.05) / (base + 0.05)
                    #expect(ratio >= 4.5, "\(scheme) · \(foreground) / \(background)")
                }
            }
        }
    }

    private func luminance(_ color: Color, in environment: EnvironmentValues) throws -> Double {
        let value = color.resolve(in: environment)
        try #require(value.opacity == 1)
        return 0.2126 * Double(value.linearRed) + 0.7152 * Double(value.linearGreen)
            + 0.0722 * Double(value.linearBlue)
    }
}
#endif
