//
//  filmfreaksApp.swift
//  filmfreaks
//
//  Created by Marc Fechner on 28.11.25.
//

internal import SwiftUI
import Foundation

@main
struct filmfreaksApp: App {
    @UIApplicationDelegateAdaptor(CloudKitShareAppDelegate.self) private var appDelegate
    @StateObject private var appState = FilmfreaksAppState()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
        if RatingDraftUITestConfiguration.isEnabled { return }
        #endif
        GroupActivitySessionStateStore.registerAppLaunch()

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
        } else if let live = appState.live {
            FilmfreaksLiveAppRoot(state: live, scenePhase: scenePhase)
        }
        #else
        if let live = appState.live {
            FilmfreaksLiveAppRoot(state: live, scenePhase: scenePhase)
        }
        #endif
    }
}
