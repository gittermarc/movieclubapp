#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
final class AppearanceHostProbe {
    struct Sample: Equatable {
        let owner: ObjectIdentifier
        let identity: UUID
        let canvas: [Int]
        let accent: [Int]
        let accessibility: MovieDetailAccessibilitySettings
        let hasRoot: Bool
    }

    var sample: Sample?
    var label: [Int]?
    var progress: [Int]?

    func mount<V: View>(_ page: V) throws -> UIWindow {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: page)
        window.isHidden = false
        return window
    }

    func close(_ window: UIWindow) {
        window.isHidden = true
        window.rootViewController = nil
    }
}

@MainActor
struct AppearanceHostedPage: View {
    let sink: AppearanceHostProbe
    @State private var identity = UUID()
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.self) private var environment
    var reader = AppearancePaletteReader()

    var body: some View {
        let palette = reader.current ?? reader.palette(for: display)
        let value = AppearanceHostProbe.Sample(
            owner: ObjectIdentifier(display), identity: identity,
            canvas: AppearanceColorProbe(palette.canvas, in: environment).bytes,
            accent: AppearanceColorProbe(palette.accent, in: environment).bytes,
            accessibility: palette.accessibility, hasRoot: environment.movieClubAppearance != nil
        )
        VStack {
            Button {} label: { AppearanceHostedLabel(sink: sink, loading: false) }
                .appearancePrimaryAction(display)
                .tint(.purple)
            Button {} label: { AppearanceHostedLabel(sink: sink, loading: true) }
                .appearancePrimaryAction(display)
                .disabled(true)
            Button("Option") {}
                .appearanceSecondaryAction(display)
        }
        .background(palette.canvasColor(standard: .clear))
        .onChange(of: value, initial: true) { _, resolved in sink.sample = resolved }
    }
}

@MainActor
private struct AppearanceHostedLabel: View {
    let sink: AppearanceHostProbe
    let loading: Bool
    @Environment(\.self) private var environment

    var body: some View {
        let bytes = environment.appearanceActionInk.map {
            AppearanceColorProbe($0, in: environment).bytes
        }
        HStack {
            if loading { ProgressView() }
            Text(loading ? "Wird gespeichert" : "Speichern")
        }
        .onChange(of: bytes, initial: true) { _, ink in
            if loading { sink.progress = ink } else { sink.label = ink }
        }
    }
}
#endif
