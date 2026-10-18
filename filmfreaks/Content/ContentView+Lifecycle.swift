internal import SwiftUI

extension ContentView {
    /// Only app-level coordination belongs to the root. Library inputs are
    /// observed exactly once by MovieLibraryView.
    func applyingLifecycleObservers<Root: View>(to root: Root) -> some View {
        root
            .onAppear {
                if !hasSeenQuickStart { route = .quickStart }
                updateOnboardingCompletionFlag()
            }
            .onChange(of: movieStore.ratingWriteContext) { _, _ in updateOnboardingCompletionFlag() }
            .onChange(of: movieStore.currentGroupName) { _, _ in updateOnboardingCompletionFlag() }
            .onChange(of: movieStore.movies.count) { _, _ in updateOnboardingCompletionFlag() }
            .onChange(of: movieStore.backlogMovies.count) { _, _ in updateOnboardingCompletionFlag() }
            .onChange(of: userStore.users.count) { _, _ in updateOnboardingCompletionFlag() }
            .onReceive(NotificationCenter.default.publisher(for: .pushDeepLinkRequested)) { note in
                handlePushDeepLink(note.userInfo)
            }
    }
}
