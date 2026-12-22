import Foundation
internal import SwiftUI

struct MovieNightPollAnswerOverview: View {
    @ObservedObject var model: MovieNightPollBallotModel
    let poll: MovieNightPoll
    let status: MovieNightPollAnswerStatus
    let statusText: String
    let comparison: MovieNightPollComparison?
    let times: MovieNightPollTimes?
    let open: Bool
    @EnvironmentObject private var display: DisplaySettings
    @MovieNightTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(poll.title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("movieNight.poll.detail.title")
            if open, model.authority?.actorID != nil, status.issue == nil {
                Text("Wann kannst du?").font(.headline).accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("movieNight.poll.question")
                Text("Du kannst Termine offen lassen. Ob du zum Filmabend kommst, sagst du später separat zu.")
                    .font(.callout).foregroundStyle(theme.metadata)
            } else {
                Text(statusText + " · Nur lesen").font(.subheadline.bold())
            }
            if let note = poll.note, !note.isEmpty { Text(note) }
            if open, model.authority?.actorID == nil {
                Text("Wähle zum Antworten ein aktuelles Mitglied der Gruppe mit bestätigtem Schreibzugang.")
                    .font(.callout)
            } else if let issue = status.issue, open || model.isProtected {
                Text(issue).font(.callout)
            }
            if model.authority?.actorID == poll.creatorID,
               let publication = model.nights.pollPublicationSyncMessage(groupID: poll.groupId, pollID: poll.id) {
                Text(publication).font(.footnote).foregroundStyle(theme.metadata)
                    .accessibilityIdentifier("movieNight.poll.publication.sync")
            }
            if model.requiresReview && open { review }
            if let message = status.feedback {
                Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.feedback")
            }
            if let sync = status.sync, sync != status.feedback {
                Text(sync).font(.callout).accessibilityIdentifier("movieNight.poll.sync")
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var review: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Die Frage oder deine gespeicherte Antwort hat sich geändert. Dein Entwurf bleibt erhalten.")
                .font(.callout.weight(.medium))
            if let comparison, let times, let ownID = model.authority?.actorID {
                ForEach(comparison.chronologicalOptions) { option in
                    VStack(alignment: .leading, spacing: 3) {
                        MovieNightPollTimeText(time: times.label(for: option))
                        Text("Aktuell gespeichert: \(comparison.savedLabel(memberID: ownID, optionID: option.id))")
                        Text("Deine Eingabe: \(MovieNightPollComparison.label(model.answers[option.id]))")
                    }
                    .font(.callout).accessibilityElement(children: .combine)
                }
            }
            Button("Aktuellen Stand als Ausgangslage prüfen") { model.reviewLatest() }
                .appearanceSecondaryAction(display).frame(minHeight: 44)
                .disabled(!model.canReviewLatest)
                .accessibilityIdentifier("movieNight.poll.review")
        }
        .padding(12).movieNightInsetSurface()
    }
}
