internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct AppearancePaletteTests {
    @Test func originalDesignValuesMatchResolvedSRGBInBothContrastModes() throws {
        for high in [false, true] {
            try expectDesign(.redCarpet, context: AppearanceTestContext(.dark, high: high),
                             expected: [0x1B0B14, 0x4B1629, 0x351321, 0x591125, 0x63303A, 0x63303A,
                                        0xFFF2DC, 0xE4C0BA, 0xFFD383, 0x1B0B14, 0x925A46, 0xFFD383])
            try expectDesign(.driveIn, context: AppearanceTestContext(.light, high: high),
                             expected: [0xFFF3D6, 0xFFFCF3, 0xF8E9C9, 0xFFF3D6, 0xE2E9FF, 0xFFDFB4,
                                        0x112456, 0x485575, 0x153FC4, 0xFFFFFF, 0xADBAD9, 0xC43921])
        }
    }

    private func expectDesign(_ style: AppearanceSurfaceStyle, context: AppearanceTestContext,
                              expected: [UInt32]) throws {
        let palette = context.resolve(style, .transient())
        let action = try #require(palette.primaryAction)
        let actual = [palette.canvas, palette.card, palette.inset, palette.header,
                      palette.softAccent, palette.dateSurface, palette.text, palette.metadata,
                      palette.accent, action.foreground, palette.decorativeLine, palette.ornament]
        try #require(actual.count == expected.count)
        for index in expected.indices {
            let value = context.sample(actual[index])
            #expect(value.matches(expected[index]), "\(style) · role \(index) · \(value.bytes)")
        }
        #expect(action.fill == palette.accent)
        #expect(palette.controlOutline == (context.access.increasedContrast ? palette.text : palette.accent))
        #expect(!palette.usesSystemMaterial)
        if style == .redCarpet {
            #expect(palette.selection.fill == palette.softAccent)
            #expect(palette.selection.foreground == palette.accent)
        } else {
            #expect(palette.selection.fill == action.fill)
            #expect(palette.selection.foreground == action.foreground)
        }
    }

    @Test func switchingTheEffectiveSchemeRestoresTheOriginalWithoutEditingSettings() {
        let settings = DisplaySettings.transient()
        settings.colorScheme = .system
        settings.accentColor = .brown
        let light = AppearanceTestContext(.light)
        let dark = AppearanceTestContext(.dark)
        for style in [AppearanceSurfaceStyle.redCarpet, .driveIn] {
            let original = style == .redCarpet ? dark : light
            let alternate = style == .redCarpet ? light : dark
            let start = original.resolve(style, settings)
            let other = alternate.resolve(style, settings)
            #expect(other.style == style)
            let expected: UInt32 = style == .redCarpet ? 0xFFF4EC : 0x091632
            #expect(alternate.sample(other.canvas).matches(expected))
            #expect(other.accent != start.accent)
            let restored = original.resolve(style, settings)
            #expect(restored.canvas == start.canvas)
            #expect(restored.accent == start.accent)
        }
        #expect(settings.colorScheme == .system)
        #expect(settings.accentColor == .brown)
        #expect(settings.defaults == nil)
        #expect(settings.archive == nil)
    }

    @Test func standardDelegatesToExistingDynamicRolesAndPresets() {
        let identifiers = AppearanceSurfaceStyle.allCases.map(\.rawValue)
        #expect(identifiers == ["standard", "redCarpet", "driveIn"])
        let settings = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.blockbuster, .filmNoir, .festivalCut, .neonNight] {
            settings.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for opaque in [false, true] {
                    let context = AppearanceTestContext(scheme, opaque: opaque)
                    let palette = context.resolve(.standard, settings)
                    #expect(palette.style == .standard)
                    #expect(palette.canvas == Color(.systemGroupedBackground))
                    #expect(palette.card == Color(.secondarySystemGroupedBackground))
                    #expect(palette.text == Color.primary)
                    #expect(palette.metadata == Color.secondary)
                    #expect(palette.softAccent == settings.tintSoftBackground)
                    #expect(palette.controlOutline == settings.tintStroke)
                    #expect(palette.accent == settings.tintColor)
                    #expect(palette.primaryAction == nil)
                    #expect(palette.usesSystemMaterial == !opaque)
                    #expect(settings.currentPreset == preset)
                }
            }
        }
    }
}
