#if DEBUG && targetEnvironment(simulator)
internal import CoreGraphics
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

/// Keep one controller attached for the entire width, including state changes.
@MainActor
final class CollectionExportHostingWindow {
    private let window: CollectionExportTestWindow
    private let host: CollectionExportHostingController
    private let viewport: CGSize
    private let calendar: Calendar
    private let display: DisplaySettings
    private(set) var verifiedLayoutCount = 0

    init(width: Int) throws {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        window = CollectionExportTestWindow(windowScene: scene)
        host = CollectionExportHostingController(rootView: AnyView(EmptyView()))
        viewport = CGSize(width: CGFloat(width), height: 760)
        var fixed = Calendar(identifier: .gregorian)
        fixed.locale = Locale(identifier: "de_DE")
        fixed.timeZone = .gmt
        calendar = fixed
        display = DisplaySettings.transient()
        window.frame = CGRect(origin: .zero, size: viewport)
    }

    func close() {
        window.isHidden = true
        window.rootViewController = nil
    }

    private func verifyAttachment() throws {
        try #require(window.rootViewController === host && !window.isHidden && !window.isKeyWindow)
        try #require(host.viewIfLoaded?.window === window)
        try #require(host.appearances == 1 && host.departures == 0)
    }

    private func mount<V: View>(_ page: V) async throws -> UIView {
        host.rootView = AnyView(page.id(verifiedLayoutCount))
        if verifiedLayoutCount == 0 {
            window.rootViewController = host
            window.isHidden = false
            try await dataSafetyEventually("Das Export-Testfenster muss vollständig erschienen sein.") {
                self.host.appearances > 0 && self.host.viewIfLoaded?.window === self.window
            }
        }
        try verifyAttachment()
        return try #require(host.viewIfLoaded)
    }

    func check(_ name: String, opening: CollectionExportOpening, actions: [String], texts: [String]) async throws {
        let heading = try #require(texts.first)
        var standardHeight: CGFloat?
        for size in [DynamicTypeSize.large, .accessibility5] {
            for color in [ColorScheme.light, .dark] {
                for contrast in [false, true] {
                    for reduced in [false, true] {
                        let label = "\(name) · \(viewport.width) pt · \(size) · \(color) · Kontrast \(contrast) · Bewegung reduziert \(reduced)"
                        let settings = MovieDetailAccessibilitySettings(
                            reduceMotion: reduced, reduceTransparency: contrast, increasedContrast: contrast
                        )
                        let frames = CollectionExportHostingFrames()
                        let page = CollectionExportView(opening: opening)
                            .frame(width: viewport.width, height: viewport.height, alignment: .topLeading)
                            .collectionExportFootprint("viewport")
                            .environment(\.collectionExportGeometry, { role, frame in frames.latest[role] = frame })
                            .environmentObject(display)
                            .environment(\.calendar, calendar)
                            .environment(\.timeZone, calendar.timeZone)
                            .environment(\.locale, Locale(identifier: "de_DE"))
                            .environment(\.displayScale, 2)
                            .environment(\.dynamicTypeSize, size)
                            .environment(\.colorScheme, color)
                            .environment(\.movieDetailAccessibilityOverride, settings)
                            .ignoresSafeArea()
                        let root = try await mount(page)
                        try await frames.verify(label, root: root, viewport: viewport, actions: actions, texts: texts)
                        let frame = try #require(frames.latest[heading])
                        if size == .large {
                            standardHeight = frame.height
                        } else {
                            let reference = try #require(standardHeight)
                            #expect(frame.height > reference, "\(label) · \(heading) wächst nicht mit der Schrift")
                        }
                        try verifyAttachment()
                        verifiedLayoutCount += 1
                    }
                }
            }
        }
    }
}

@MainActor
private final class CollectionExportTestWindow: UIWindow {
    override var canBecomeKey: Bool { false }
}

@MainActor
private final class CollectionExportHostingController: UIHostingController<AnyView> {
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
