#if DEBUG
internal import SwiftUI

/// Exercises AppShellView itself, including its actual feature/navigation hosts.
@MainActor
struct AppShellUITestFixtureRoot: View {
    @StateObject private var fixture = AppShellUITestFixture()

    var body: some View {
        AppShellView(shellState: fixture.shellState, draftStore: fixture.draftStore,
                     pushInbox: fixture.pushInbox, isReady: fixture.isReady,
                     searchViewModel: fixture.searchViewModel)
            .environmentObject(fixture.movieStore)
            .environmentObject(fixture.userStore)
            .environmentObject(fixture.movieNightStore)
            .environmentObject(fixture.goalsStore)
            .environmentObject(fixture.groupStore)
            .environmentObject(fixture.displaySettings)
            .environmentObject(NetworkMonitor.shared)
            .defaultAppStorage(AppShellUITestConfiguration.defaults)
            .environment(\.appShellUITestControls, AppShellUITestControlsActions(
                openActivity: { fixture.shellState.request(.activity) },
                openDiscover: { fixture.shellState.request(.discover(focusSearch: false)) },
                enqueuePush: fixture.enqueuePush,
                toggleDraftFailure: fixture.toggleDraftFailure,
                failsDraftWrites: fixture.failsDraftWrites
            ))
            .safeAreaInset(edge: .top, spacing: 0) { fixtureControls }
            .onReceive(fixture.movieStore.$currentGroupId) { groupID in
                if fixture.userStore.currentGroupId != groupID {
                    fixture.userStore.currentGroupId = groupID
                    fixture.userStore.users = AppShellUITestFixture.members
                    fixture.userStore.selectedUser = AppShellUITestFixture.members[0]
                }
            }
    }

    private var fixtureControls: some View {
        VStack(spacing: 2) {
            if let error = fixture.preparationError {
                Text(error).accessibilityIdentifier("shell.fixture.error")
            } else {
                Text("Isolierte produktive Shell").accessibilityIdentifier("shell.fixture.ready")
            }
            Text(fixture.storeIdentity).accessibilityIdentifier("shell.fixture.storeIdentity")
                .font(.system(size: 6))
            AppShellUITestStatusView(movieStore: fixture.movieStore, userStore: fixture.userStore,
                                     shellState: fixture.shellState, pushInbox: fixture.pushInbox)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 5) {
                    control("Bereit", id: "ready") { fixture.isReady = true }
                    control("Gruppe wechseln", id: "group", action: fixture.switchGroup)
                    control("Profil wechseln", id: "profile", action: fixture.switchProfile)
                    control("Push", id: "push", action: fixture.enqueuePush)
                    control("Bewerten", id: "rating", action: fixture.openRating)
                    control("Film", id: "movie") { fixture.shellState.request(.movie(AppShellUITestFixture.movieID)) }
                    control("Offene Bewertungen", id: "missing") { fixture.shellState.request(.moviesMissingOwnRatings) }
                    control("Timeline", id: "timeline") { fixture.shellState.request(.statistics(.timeline)) }
                    control("Ziele", id: "goals") { fixture.shellState.request(.statistics(.goals)) }
                    control("Geschmack", id: "taste") { fixture.shellState.request(.statistics(.tasteDynamics)) }
                }
            }
            .accessibilityIdentifier("shell.fixture.controls")
        }
        .font(.caption2)
        .padding(4)
        .background(.bar)
        .accessibilityElement(children: .contain)
    }

    private func control(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action).buttonStyle(.bordered)
            .accessibilityIdentifier("shell.fixture.\(id)")
    }
}
#endif
