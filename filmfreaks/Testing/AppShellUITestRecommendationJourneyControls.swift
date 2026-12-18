#if DEBUG
import Foundation
internal import SwiftUI

/// The panel can navigate to the normal poll list. Only production actions
/// may add a movie, choose a winner or apply it to the event.
@MainActor
struct AppShellUITestRecommendationJourneyControls: View {
    @ObservedObject var fixture: AppShellUITestFixture
    @ObservedObject var movies: MovieStore
    @ObservedObject var nights: MovieNightStore
    @State private var confirmedID = "none"

    var body: some View {
        VStack(spacing: 1) {
            HStack {
                status("store", fixture.storeIdentity)
                status("addedID", confirmedID)
                status("backlogCount", String(movies.backlogMovies.count))
            }
            if AppShellUITestConfiguration.usesAcceptanceData {
                HStack {
                    status("state", fixture.acceptanceState)
                    if let error = fixture.acceptanceError { status("error", error) }
                    status("optionMovieID", optionMovieID)
                    status("chosenID", chosenID)
                }
                Button {
                    fixture.shellState.request(.polls)
                } label: {
                    Text("Abstimmungen").font(.system(size: 12))
                        .frame(minWidth: 96, minHeight: 44).contentShape(Rectangle())
                }
                .accessibilityIdentifier("shell.fixture.acceptance.polls")
            }
        }
        .accessibilityElement(children: .contain)
        .task(id: movies.libraryRevision) {
            guard movies.backlogMovies.contains(where: { $0.tmdbId == 951_001 }) else {
                confirmedID = "none"
                return
            }
            // Drain the local writer before a test is allowed to end the process.
            movies.persistence.flushPendingWritesForTesting()
            do {
                confirmedID = try fixture.confirmedRecommendationID().uuidString
            } catch {
                confirmedID = "invalid"
            }
        }
    }

    private var optionMovieID: String {
        let data = AppShellUITestAcceptanceData.self
        guard let poll = nights.pollsByGroup[AppShellUITestFixture.groupA]?.first(where: { $0.id == data.filmPollID }),
              let content = try? poll.filmContent(), content.eventID == fixture.acceptanceEventID,
              content.options.count == 2,
              content.options.contains(where: { $0.movieRef.movieId == data.alternativeID }),
              let added = content.options.first(where: { $0.id == data.filmOptionID }),
              added.movieRef.tmdbId == 951_001 else { return "missing" }
        return added.movieRef.movieId.uuidString
    }

    private var chosenID: String {
        guard let event = try? fixture.acceptanceEvent() else { return "missing" }
        return event.suggestedMovie?.movieId.uuidString ?? "none"
    }

    private func status(_ key: String, _ value: String) -> some View {
        Text(verbatim: value).font(.system(size: 6)).lineLimit(1)
            .accessibilityLabel(Text(verbatim: value))
            .accessibilityIdentifier("shell.fixture.acceptance." + key)
    }
}
#endif
