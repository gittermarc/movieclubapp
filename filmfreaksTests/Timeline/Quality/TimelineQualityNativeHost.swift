import Foundation
internal import SwiftUI
import UIKit
import Testing
@testable import filmfreaks

struct TimelineQualityNativeSnapshot {
    let cardSize: CGSize
    let imageTargets: [ImagePixelSize]
}

@MainActor
extension TimelineQualityTestSupport {
    static func acceptedImageTargets<Content: View>(
        _ content: Content, viewport: CGSize, imageFails: Bool = false
    ) async throws -> [ImagePixelSize] {
        let probe = TimelineQualityNativeProbe()
        let snapshot = try await capture(content, viewport: viewport, size: .large, probe: probe, imageFails: imageFails) {
            !probe.targets.isEmpty
        }
        return snapshot.imageTargets
    }

    static func settledCard(
        _ movie: Movie, width: CGFloat, size: DynamicTypeSize,
        expectedPosterSize: CGSize, expectedMode: TimelineCardLayoutMode
    ) async throws -> TimelineQualityNativeSnapshot {
        let probe = TimelineQualityNativeProbe()
        let expectedTarget = try #require(PosterImageRequest(
            path: movie.posterPath, pointSize: expectedPosterSize, displayScale: 2, fillsBounds: true
        ).target)
        let content = ScrollView {
            card(movie)
                .frame(width: width)
                .onGeometryChange(for: CGSize.self) { $0.size } action: { probe.cardSize = $0 }
        }
        .coordinateSpace(name: TimelinePosterCardView.coordinateSpaceName)
        return try await capture(content, viewport: CGSize(width: width, height: 900), size: size, probe: probe) {
            let heightFits: Bool
            switch expectedMode {
            case .overlay: heightFits = abs(probe.cardSize.height - expectedPosterSize.height) < 0.5
            case .stacked: heightFits = probe.cardSize.height > expectedPosterSize.height
            case .sideBySide: heightFits = probe.cardSize.height >= expectedPosterSize.height - 0.5
            }
            return probe.targets.contains(expectedTarget)
                && abs(probe.cardSize.width - width) < 0.5
                && heightFits
        }
    }

    private static func capture<Content: View>(
        _ content: Content, viewport: CGSize, size: DynamicTypeSize,
        probe: TimelineQualityNativeProbe, imageFails: Bool = false, isSettled: @MainActor () -> Bool
    ) async throws -> TimelineQualityNativeSnapshot {
        let defaults = try TestUserDefaultsSuite(prefix: "timeline-quality-native")
        defer { defaults.clear() }
        let images = CachedImageClient(
            load: { _, _ in
                if imageFails { throw URLError(.cancelled) }
                return .data(ImageArtworkTestSupport.png)
            },
            observe: { request, state in
                let terminalState: CachedImageState = imageFails ? .failure : .success
                if state == terminalState, let target = request.target { probe.targets.append(target) }
            }
        )
        let host = UIHostingController(rootView: content
            .frame(width: viewport.width, height: viewport.height)
            .environmentObject(DisplaySettings(defaults: defaults.defaults))
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
            .environment(\.dynamicTypeSize, size)
            .environment(\.displayScale, 2)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true
            ))
            .environment(\.cachedImageClient, images)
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
        // A local non-key window permits real SwiftUI image tasks without
        // taking keyboard focus or changing the application's selected view.
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await dataSafetyEventually("The native timeline layout and its in-memory poster must reach the expected geometry.") {
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            return isSettled()
        }
        return TimelineQualityNativeSnapshot(cardSize: probe.cardSize, imageTargets: probe.targets)
    }
}

@MainActor
private final class TimelineQualityNativeProbe {
    var cardSize: CGSize = .zero
    var targets: [ImagePixelSize] = []
}
