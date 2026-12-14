#if DEBUG
internal import SwiftUI

/// Read the mounted editor and the same shell stores from inside the modal.
/// The contribution count continues to refer to the completed movie when
/// the next editor opens. A missing movie must never look like zero ratings.
@MainActor
struct AppShellUITestAcceptanceRatingStatus: View {
    @ObservedObject var shell: AppShellState
    @EnvironmentObject private var movies: MovieStore
    let request: MovieRatingFlowRequest
    let detailCount: Int

    var body: some View {
        let completed = movies.movies.first { $0.id == AppShellUITestFixture.backlogID }
        let current = request.writeContext == movies.ratingWriteContext
            && shell.presentation == .rating(request)
        HStack(spacing: 4) {
            status("selectedTab", shell.selectedTab.rawValue)
            status("movieID", current ? request.movieId.uuidString : "stale")
            status("ratingCount", completed.map { String($0.ratings.count) } ?? "missing")
            status("detailInstanceCount", String(detailCount))
        }
        .font(.system(size: 7))
        .accessibilityElement(children: .contain)
    }

    private func status(_ key: String, _ value: String) -> some View {
        Text(verbatim: value).accessibilityIdentifier("shell.fixture.acceptance.sheet." + key)
    }
}
#endif
