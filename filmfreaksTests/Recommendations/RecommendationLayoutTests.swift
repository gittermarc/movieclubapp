#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

@Suite(.serialized)
@MainActor
struct RecommendationLayoutTests {
    @Test(arguments: [280, 320, 768, 1024])
    func discoveryAndDetails(width: Int) async throws {
        for layout in try RecommendationLayout.matrix(width) {
            try await layout.checkDiscovery()
            try await layout.checkDetails()
        }
    }

    @Test(arguments: [280, 320, 768, 1024])
    func feedbackAndSettings(width: Int) async throws {
        for layout in try RecommendationLayout.matrix(width) {
            try await layout.checkFeedback()
        }
    }

    @Test(arguments: [280, 320, 768, 1024])
    func library(width: Int) async throws {
        for layout in try RecommendationLayout.matrix(width) {
            try await layout.checkLibrary()
        }
    }

    @Test(arguments: [280, 320, 768, 1024])
    func nightPickers(width: Int) async throws {
        for layout in try RecommendationLayout.matrix(width) {
            try await layout.checkEditPicker()
            try await layout.checkPollPicker()
        }
    }
}

@MainActor
struct RecommendationLayout {
    typealias Part = MovieRecommendationPart

    let width: CGFloat
    let size: DynamicTypeSize
    let adapted: Bool
    let title = "Die unerwartete Reise durch die nächtlichen Straßen einer vergessenen Stadt"
    let display = DisplaySettings.transient()

    private var appearance: MovieClubAppearance? {
        guard display.surfaceStyle != .standard else { return nil }
        let scheme: ColorScheme = adapted ? .dark : .light
        let context = AppearanceTestContext(scheme, high: adapted, opaque: adapted)
        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
        return MovieClubAppearance(settings: display, scheme: scheme, source: .currentSetting, palette: palette)
    }

    static func matrix(_ width: Int) throws -> [Self] {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return [DynamicTypeSize.large, .accessibility5].flatMap { size in
            [false, true].map { Self(width: CGFloat(width), size: size, adapted: $0) }
        }
    }

    /// Keep a bounded canvas for long rows. A scrollable host may have many
    /// sections above the controls under test, even in this taller viewport.
    func measure<V: View>(_ name: String, actions: [Part], texts: [Part] = [],
                          scroll: RecommendationLayoutScroll = .initial,
                          @ViewBuilder content: () -> V) async throws {
        let label = "\(name) · \(width) pt · \(size) · adapted \(adapted)"
        let frames = RecommendationLayoutFrames()
        let parts = actions + texts
        let height: CGFloat = size.isAccessibilitySize ? (width < 400 ? 5_200 : 3_600) : 2_000
        let viewport = CGSize(width: width, height: height)
        let images = CachedImageClient(load: { _, _ in .data(ImageArtworkTestSupport.png) })
        let avatars = MemberAvatarImageClient(fileURL: { _, _ in ImageArtworkTestSupport.url },
            cache: MemberAvatarImageCache(read: { _ in ImageArtworkTestSupport.png }))
        let host = UIHostingController(rootView: content()
            .frame(width: width, height: viewport.height, alignment: .topLeading)
            .recommendationFootprint(.host)
            .environment(\.movieRecommendationProbe, { part, frame in frames.latest[part] = frame })
            .environmentObject(display)
            .environment(\.movieClubAppearance, appearance)
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
            .environment(\.dynamicTypeSize, size)
            .environment(\.displayScale, 2)
            .environment(\.colorScheme, adapted ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: adapted, reduceTransparency: adapted, increasedContrast: adapted
            ))
            .environment(\.cachedImageClient, images)
            .environment(\.memberAvatarImageClient, avatars)
            .ignoresSafeArea())
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let window: UIWindow
        if let scene {
            window = UIWindow(windowScene: scene)
        } else {
            window = UIWindow(frame: CGRect(origin: .zero, size: viewport))
        }
        window.frame = CGRect(origin: .zero, size: viewport)
        window.rootViewController = host
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        do {
            try await dataSafetyEventually("\(label) · expected stable frames for \(parts)") {
                host.view.setNeedsLayout()
                host.view.layoutIfNeeded()
                let ready = scroll.isReady(in: host.view, viewport: frames.latest[.host],
                                           measured: parts.compactMap { frames.latest[$0] },
                                           expected: parts.count)
                return frames.stable(parts + [.host], ready: ready)
            }
        } catch {
            let missing = parts.filter { frames.latest[$0]?.isEmpty != false }
            Issue.record("\(label) · missing \(missing) · last frames \(frames.latest)")
            throw error
        }
        try frames.check(label, width: width, parts: parts, actions: Set(actions))
    }
}

@MainActor
private final class RecommendationLayoutFrames {
    typealias Part = MovieRecommendationPart

    var latest: [Part: CGRect] = [:]
    private var previous: [Part: CGRect] = [:]
    private var unchanged = 0

    func stable(_ parts: [Part], ready: Bool) -> Bool {
        defer { previous = latest }
        guard ready, previous == latest, parts.allSatisfy({ latest[$0]?.isEmpty == false }) else {
            unchanged = 0
            return false
        }
        unchanged += 1
        return unchanged >= 2
    }

    func check(_ label: String, width: CGFloat, parts: [Part], actions: Set<Part>) throws {
        let bounds = try #require(latest[.host])
        #expect(abs(bounds.width - width) <= 0.5, "\(label) · host \(bounds)")
        for (index, part) in parts.enumerated() {
            let frame = try #require(latest[part])
            let details = "\(label) · \(part) \(frame)"
            #expect(bounds.insetBy(dx: -0.5, dy: -0.5).contains(frame), "\(details) outside \(bounds)")
            if actions.contains(part) {
                #expect(frame.width >= 44 && frame.height >= 44, "\(details) below 44 × 44 pt")
            }
            for other in parts.prefix(index) {
                let otherFrame = try #require(latest[other])
                let overlap = frame.intersection(otherFrame)
                #expect(overlap.isEmpty || overlap.width <= 0.5 || overlap.height <= 0.5,
                        "\(details) overlaps \(other) \(otherFrame)")
            }
        }
    }
}
#endif
