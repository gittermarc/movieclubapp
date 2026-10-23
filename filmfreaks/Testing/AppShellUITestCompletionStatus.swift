#if DEBUG
internal import SwiftUI

struct AppShellUITestCompletionStatus: View {
    @ObservedObject var movies: MovieStore
    @ObservedObject var nights: MovieNightStore

    var body: some View {
        let event = nights.events(for: movies.currentGroupId ?? "").first { $0.id == AppShellUITestClubData.nextNightID }
        VStack(spacing: 1) {
            Text(event?.completion?.completionID.uuidString ?? "none")
                .accessibilityIdentifier("shell.fixture.completion.saved")
            Text(event?.completion?.actualMovie?.movieId.uuidString ?? "none")
                .accessibilityIdentifier("shell.fixture.completion.actual")
            Text(movies.backlogMovies.contains { $0.id == AppShellUITestFixture.backlogID } ? "backlog" : "watched")
                .accessibilityIdentifier("shell.fixture.completion.source")
            Text("\(movies.movies.first { $0.id == AppShellUITestFixture.backlogID }?.ratings.count ?? 0)")
                .accessibilityIdentifier("shell.fixture.completion.ratings")
            Text(movies.movies.first { $0.id == AppShellUITestFixture.movieID }?.watchedDate.map {
                String($0.timeIntervalSince1970)
            } ?? "unknown")
            .accessibilityIdentifier("shell.fixture.completion.original-date")
        }
        .font(.system(size: 5)).lineLimit(1)
    }
}
#endif
