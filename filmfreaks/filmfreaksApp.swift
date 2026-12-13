//
//  filmfreaksApp.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

internal import SwiftUI
internal import UIKit
import Combine
import Foundation

@main
struct filmfreaksApp: App {
    // Prepare before the stored-property wrappers. The delegate and AppState
    // also prepare their own entry points before touching any live dependency.
    private let runtimeAtLaunch = DataSafetyRuntime.prepareForAppBootstrap()
    @UIApplicationDelegateAdaptor(CloudKitShareAppDelegate.self) private var appDelegate
    @StateObject private var appState = FilmfreaksAppState()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        guard runtimeAtLaunch.allowsLiveServices,
              DataSafetyRuntime.allowsLiveServices else { return }
        // Make HTTP caching for images much more effective across app launches.
        let memory = 100 * 1024 * 1024  // 100 MB
        let disk   = 500 * 1024 * 1024  // 500 MB
        URLCache.shared = URLCache(memoryCapacity: memory, diskCapacity: disk, diskPath: "filmfreaks-urlcache")
    }

    var body: some Scene {
        WindowGroup {
            appRoot
        }
    }

    @ViewBuilder
    private var appRoot: some View {
        #if DEBUG
        if RatingDraftUITestConfiguration.isEnabled {
            RatingDraftUITestFixtureRoot()
        } else if AppShellUITestConfiguration.isEnabled {
            AppShellUITestFixtureRoot()
        } else {
            applicationRoot
        }
        #else
        applicationRoot
        #endif
    }

    @ViewBuilder
    private var applicationRoot: some View {
        if let live = appState.live {
            FilmfreaksLiveAppRoot(state: live, scenePhase: scenePhase)
        } else if DataSafetyRuntime.allowsLiveServices {
            // A locked cold launch must not interpret inaccessible files as
            // a new installation. Recheck on mount in case unlock came first.
            SplashView()
                .onAppear { appState.startWhenAvailable() }
                .onReceive(NotificationCenter.default.publisher(
                    for: UIApplication.protectedDataDidBecomeAvailableNotification
                )) { _ in appState.startWhenAvailable() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { appState.startWhenAvailable() }
                }
        } else {
            DataSafetyIsolationStatusView()
        }
    }
}
