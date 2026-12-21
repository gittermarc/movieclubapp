#if targetEnvironment(simulator)
import CoreFoundation
internal import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import filmfreaks

@MainActor
struct YearInReviewDesignResourceTests {
    @Test func cinemaIsAnAppAssetAndStudyImagesStayOutOfTheBundle() throws {
        let bundle = try isolatedAppBundle()
        let image = try #require(UIImage(named: "FilmjahrKinosaal", in: bundle, compatibleWith: nil))
        let bitmap = try #require(image.cgImage)
        #expect(bitmap.width == 1_774)
        #expect(bitmap.height == 887)
        for file in ["Gestaltung.md", "TMC-Filmjahr-Vorschau.png", "Szenen.jpg",
                     "Karte-Kinosaal.png", "Karte-Siegercover.png", "Filme-und-Portraets.png"] {
            #expect(bundle.url(forResource: file, withExtension: nil) == nil)
        }
    }

    @Test func appRegistersEachBundledFaceByItsActualPostScriptName() throws {
        let bundle = try isolatedAppBundle()
        let entries = try #require(bundle.object(forInfoDictionaryKey: "UIAppFonts") as? [String])
        let faces = [
            ("BebasNeue_400Regular.ttf", "BebasNeue-Regular"),
            ("DMMono_400Regular.ttf", "DMMono-Regular"),
            ("DMSans_400Regular.ttf", "DMSans-Regular"),
            ("DMSans_700Bold.ttf", "DMSans-Bold"),
            ("PlayfairDisplay_400Regular_Italic.ttf", "PlayfairDisplay-Italic")
        ]
        for (file, expectedName) in faces {
            let registrations = entries.filter { $0 == file }
            #expect(registrations.count == 1)
            let url = try #require(bundle.url(forResource: file, withExtension: nil))
            let provider = try #require(CGDataProvider(url: url as CFURL))
            let face = try #require(CGFont(provider))
            let name = try #require(face.postScriptName)
            let actualName = name as String
            #expect(actualName == expectedName)
            let font = try #require(UIFont(name: actualName, size: 20))
            #expect(font.fontName == expectedName)
        }
    }

    @Test func allFourFontLicensesShipWithTheApp() throws {
        let bundle = try isolatedAppBundle()
        for name in ["OFL-bebas-neue", "OFL-dm-mono", "OFL-dm-sans", "OFL-playfair-display"] {
            let url = try #require(bundle.url(forResource: name, withExtension: "txt"))
            let license = try String(contentsOf: url, encoding: .utf8)
            #expect(license.contains("SIL Open Font License, Version 1.1"))
        }
    }

    private func isolatedAppBundle() throws -> Bundle {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let bundle = Bundle.main
        try #require(bundle.bundleURL.pathExtension == "app")
        return bundle
    }
}
#endif
