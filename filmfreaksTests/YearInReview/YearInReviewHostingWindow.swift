#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

/// One test-owned, non-key window. Its 760-point viewport stays fixed even
/// when Dynamic Type makes a report or the accessible card much taller.
@MainActor
final class YearInReviewHostingWindow {
    typealias Part = YearInReviewLayoutPart
    private let window: UIWindow
    private let viewport: CGSize
    private let calendar: Calendar
    private let display: DisplaySettings

    init(width: Int) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        window = UIWindow(windowScene: scene)
        viewport = CGSize(width: CGFloat(width), height: 760)
        var fixed = Calendar(identifier: .gregorian)
        fixed.locale = Locale(identifier: "de_DE")
        fixed.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        calendar = fixed
        display = DisplaySettings.transient()
        window.frame = CGRect(origin: .zero, size: viewport)
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    /// Keep contrast and reduced motion independent of the color scheme
    /// and of each other. Each combination receives a fresh geometry sink.
    func check<V: View>(_ name: String, actions: [Part], texts: [Part],
                        @ViewBuilder content: () -> V) async throws {
        for text in [DynamicTypeSize.large, .accessibility5] {
            for color in [ColorScheme.light, .dark] {
                for contrast in [false, true] {
                    for reduced in [false, true] {
                        let settings = MovieDetailAccessibilitySettings(
                            reduceMotion: reduced, reduceTransparency: contrast, increasedContrast: contrast
                        )
                        let label = "\(name) · \(viewport.width) pt · \(text) · \(color) · Kontrast \(contrast) · Bewegung reduziert \(reduced)"
                        let frames = YearInReviewHostingFrames()
                        let page = content()
                            .frame(width: viewport.width, height: viewport.height, alignment: .topLeading)
                            .yearInReviewFootprint(.viewport)
                            .environment(\.yearInReviewGeometry, { part, frame in frames.latest[part] = frame })
                            .environmentObject(display)
                            .environment(\.calendar, calendar)
                            .environment(\.timeZone, calendar.timeZone)
                            .environment(\.locale, Locale(identifier: "de_DE"))
                            .environment(\.displayScale, 2)
                            .environment(\.dynamicTypeSize, text)
                            .environment(\.colorScheme, color)
                            .environment(\.movieDetailAccessibilityOverride, settings)
                            .ignoresSafeArea()
                        let host = UIHostingController(rootView: page)
                        window.rootViewController = host
                        window.isHidden = false
                        defer { close() }
                        host.loadViewIfNeeded()
                        let root = try #require(host.viewIfLoaded)
                        try await frames.verify(label, root: root, viewport: viewport, actions: actions, texts: texts)
                    }
                }
            }
        }
    }
}
#endif
