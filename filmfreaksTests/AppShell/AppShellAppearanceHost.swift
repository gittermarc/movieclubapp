#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
@testable import filmfreaks

@MainActor
final class AppShellAppearanceTrace {
    var starts = 0
    var actions = 0
    var identity: UUID?
    var style: AppearanceSurfaceStyle?
}

/// Keep the selected tab away from the default, with the production context
/// and native bars. No live services, CloudKit or external image reads.
@MainActor
struct AppShellAppearanceHost: View {
    let fixture: ClubHomeFocusStoreFixture
    @ObservedObject var navigation: AppShellState
    let trace: AppShellAppearanceTrace

    var body: some View {
        let file = fixture.resources.rootURL.appendingPathComponent("avatar")
        let avatars = MemberAvatarImageClient(
            fileURL: { _, _ in file },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.resourceUnavailable) })
        )
        let action = AppShellContextAction { [trace] _ in trace.actions += 1 }
        TabView(selection: $navigation.selectedTab) {
            Tab("Club", systemImage: "person.3.fill", value: AppTab.club) { Color.clear }
            Tab("Statistik", systemImage: "chart.bar.fill", value: AppTab.stats) {
                NavigationStack {
                    AppShellTaskWitness(trace: trace)
                        .navigationTitle("Statistik")
                        .appShellContextInset()
                        .toolbar { AppShellToolbar(onPresentation: { _ in trace.actions += 1 }) }
                }
                .appShellTabBackground()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .environment(\.memberAvatarImageClient, avatars)
        .environment(\.appShellContextAction, action)
        .environment(\.clubActivityModel, fixture.activity)
        .environmentObject(fixture.movies)
        .environmentObject(fixture.nights)
        .environmentObject(fixture.users)
        .movieClubAppearance(fixture.settings)
    }
}

private struct AppShellTaskWitness: View {
    let trace: AppShellAppearanceTrace
    @State private var identity = UUID()
    var reader = AppearancePaletteReader()

    var body: some View {
        Color.clear
            .task { trace.starts += 1 }
            .onChange(of: reader.current?.style, initial: true) { _, style in
                trace.identity = identity
                trace.style = style
            }
    }
}
#endif
