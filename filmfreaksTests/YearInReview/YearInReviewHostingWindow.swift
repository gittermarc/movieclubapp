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
    private let host: YearInReviewHostingController
    private(set) var verifiedLayoutCount = 0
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
        host = YearInReviewHostingController(rootView: AnyView(EmptyView()))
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

    /// Geometry can arrive before UIKit completes the first appearance.
    /// Keep that controller attached for the entire width and reset only SwiftUI state.
    private func mount<V: View>(_ page: V) async throws -> UIView {
        host.rootView = AnyView(page.id(verifiedLayoutCount))
        if verifiedLayoutCount == 0 {
            window.rootViewController = host
            window.isHidden = false
            try await dataSafetyEventually("Das Rückblick-Testfenster muss vollständig erschienen sein.") {
                self.host.appearances > 0 && self.host.viewIfLoaded?.window === self.window
            }
        }
        try #require(window.rootViewController === host && !window.isHidden)
        try #require(host.viewIfLoaded?.window === window)
        try #require(host.appearances == 1 && host.departures == 0)
        return try #require(host.viewIfLoaded)
    }

    private func mount<V: View>(_ content: V, frames: YearInReviewHostingFrames,
                                text: DynamicTypeSize, color: ColorScheme,
                                settings: MovieDetailAccessibilitySettings) async throws -> UIView {
        let sink = YearInReviewGeometrySink { part, instance, frame in
            frames.record(part, instance: instance, frame: frame)
        }
        let page = content
            .frame(width: viewport.width, height: viewport.height, alignment: .topLeading)
            .yearInReviewFootprint(.viewport)
            .environment(\.yearInReviewGeometry, sink)
            .environmentObject(display)
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.displayScale, 2)
            .environment(\.dynamicTypeSize, text)
            .environment(\.colorScheme, color)
            .environment(\.movieDetailAccessibilityOverride, settings)
            .ignoresSafeArea()
        return try await mount(page)
    }

    #if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
    /// Warm the same non-key window once and reuse it across both openings.
    func mountVisual<V: View>(_ content: V) async throws {
        let settings = MovieDetailAccessibilitySettings(
            reduceMotion: true, reduceTransparency: false, increasedContrast: false
        )
        let root = try await mount(content, frames: YearInReviewHostingFrames(),
                                   text: .large, color: .dark, settings: settings)
        root.setNeedsLayout()
        root.layoutIfNeeded()
        try #require(root.window === window && host.appearances == 1 && host.departures == 0)
        verifiedLayoutCount += 1
    }
    #endif

    func calendarFrames(for value: YearInReviewStoryPage, text: DynamicTypeSize) async throws -> [Part: CGRect] {
        let frames = YearInReviewHostingFrames()
        let settings = MovieDetailAccessibilitySettings(
            reduceMotion: true, reduceTransparency: false, increasedContrast: false
        )
        let page = YearInReviewStoryView(page: value) { _ in }
        let root = try await mount(page, frames: frames, text: text, color: .dark, settings: settings)
        var parts: [Part] = [.viewport, .page, .storyMonthName, .storyScene(.calendar),
                             .storyFilm(0), .storyNext, .storyClose]
        parts += value.reel.months.map { Part.storyMonth($0) }
        var previous: [Part: CGRect] = [:]
        try await dataSafetyEventually("Filmkalender · stabile Geometrie bei \(viewport.width) pt · \(text)") {
            root.setNeedsLayout()
            root.layoutIfNeeded()
            defer { previous = frames.latest }
            return previous == frames.latest && parts.allSatisfy { frames.latest[$0]?.isEmpty == false }
        }
        try #require(root.window === window && host.appearances == 1 && host.departures == 0)
        verifiedLayoutCount += 1
        return frames.latest
    }

    /// Keep contrast and reduced motion independent of the color scheme
    /// and of each other. Each combination receives a fresh geometry sink.
    func check<V: View>(_ name: String, actions: [Part], texts: [Part],
                        initialAtStandardSize: [Part] = [],
                        previewGeometry: YearInReviewCardGeometry? = nil,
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
                        let root = try await mount(content(), frames: frames, text: text,
                                                   color: color, settings: settings)
                        try await frames.verify(label, root: root, viewport: viewport, actions: actions, texts: texts,
                                                initiallyVisible: text == .large ? initialAtStandardSize : [],
                                                previewGeometry: previewGeometry)
                        try #require(root.window === window && host.appearances == 1 && host.departures == 0)
                        verifiedLayoutCount += 1
                    }
                }
            }
        }
    }
}

@MainActor
private final class YearInReviewHostingController: UIHostingController<AnyView> {
    private(set) var appearances = 0
    private(set) var departures = 0

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        appearances += 1
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        departures += 1
    }
}
#endif
