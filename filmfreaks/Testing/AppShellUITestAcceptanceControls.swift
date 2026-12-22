#if DEBUG
internal import SwiftUI

/// Reads actual store results. Buttons only navigate or advance the injected clock.
struct AppShellUITestAcceptanceControls: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        VStack(spacing: 1) {
            status("state", fixture.acceptanceState)
            if let error = fixture.acceptanceError { status("error", error) }
            evidence
            HStack(spacing: 4) {
                Button("Abstimmungen") { fixture.shellState.request(.polls) }
                    .accessibilityIdentifier("shell.fixture.acceptance.polls")
                Button("Kalender") { fixture.shellState.request(.calendar) }
                    .accessibilityIdentifier("shell.fixture.acceptance.calendar")
                Button("Abend öffnen") { fixture.shellState.request(.movieNight(fixture.acceptanceEventID)) }
                    .accessibilityIdentifier("shell.fixture.acceptance.openEvent")
                Button("Beginn", action: fixture.advanceAcceptanceClock)
                    .accessibilityIdentifier("shell.fixture.acceptance.advanceClock")
            }
            .buttonStyle(.bordered).controlSize(.mini)
        }
        .font(.system(size: 6)).lineLimit(1)
    }

    private var evidence: some View {
        AppShellUITestAcceptanceEvidence(movies: fixture.movieStore, nights: fixture.movieNightStore,
            eventID: fixture.acceptanceEventID)
    }

    private func status(_ key: String, _ value: String) -> some View {
        Text(value).accessibilityIdentifier("shell.fixture.acceptance." + key)
    }
}

private struct AppShellUITestAcceptanceEvidence: View {
    @ObservedObject var movies: MovieStore
    @ObservedObject var nights: MovieNightStore
    let eventID: UUID

    var body: some View {
        let events = nights.events(for: AppShellUITestFixture.groupA)
        let event = events.first { $0.id == eventID }
        let movie = movies.movies.first { $0.id == AppShellUITestFixture.backlogID }
        let ownRating = movie?.ratings.first { $0.reviewerId == AppShellUITestFixture.members[0].id }
        VStack(spacing: 1) {
            HStack(spacing: 1) {
                status("datePollID", AppShellUITestAcceptanceData.datePollID.uuidString)
                status("dateOptionID", AppShellUITestAcceptanceData.dateOptionID.uuidString)
                status("filmPollID", AppShellUITestAcceptanceData.filmPollID.uuidString)
                status("filmOptionID", AppShellUITestAcceptanceData.filmOptionID.uuidString)
            }
            HStack(spacing: 1) {
                status("eventID", eventID.uuidString)
                status("eventCount", String(events.count))
                status("completionOperation", event?.completion?.completionID.uuidString ?? "none")
                status("movieLocation", movies.backlogMovies.contains { $0.id == AppShellUITestFixture.backlogID }
                    ? "backlog" : (movie == nil ? "missing" : "watched"))
                status("ratingCount", String(movie?.ratings.count ?? 0))
                status("textOnly", ownRating.map { $0.averageScoreNormalizedTo10 == nil && $0.fazitScore == nil ? "true" : "false" } ?? "none")
            }
            status("lastComment", ownRating?.comment ?? "none")
            #if targetEnvironment(simulator)
            if AppShellUITestFixture.usesOfflineInvitation {
                let evidence = AppShellUITestInvitationEvidence(nights)
                HStack(spacing: 1) {
                    status("invitationPolls", String(evidence.pollCount))
                    status("invitationBallots", String(evidence.ballotCount))
                    status("invitationReceipts", String(evidence.recordCount))
                    status("invitationQueued", evidence.queued ? "yes" : "no")
                }
                HStack(spacing: 1) {
                    status("invitationPollID", evidence.pollID)
                    status("invitationResultID", evidence.resultID)
                    status("invitationOperationID", evidence.operationID)
                }
            }
            #endif
        }
    }

    private func status(_ key: String, _ value: String) -> some View {
        Text(value).accessibilityIdentifier("shell.fixture.acceptance." + key)
    }
}
#endif
