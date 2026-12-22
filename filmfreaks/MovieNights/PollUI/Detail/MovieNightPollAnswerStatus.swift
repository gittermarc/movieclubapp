import Foundation
internal import SwiftUI

/// The latest receipt can move from pending to acknowledged without another
/// answer. Do not retain an earlier success message as today's sync state.
@MainActor
struct MovieNightPollAnswerStatus {
    let progress: String
    let feedback: String?
    let sync: String?
    let issue: String?

    init(model: MovieNightPollBallotModel) {
        let poll = model.pollBaseline
        let member = model.authority?.actorID
        let receipts = model.nights.pollRecords.filter {
            $0.groupID == poll.groupId && $0.pollID == poll.id
                && $0.ballot != nil && $0.ballot?.memberID == member
        }
        let removed = receipts.contains { $0.sourceRemoved == true }
        let pending = !removed && receipts.contains { $0.cloudPending }
        sync = member.flatMap { model.nights.pollSyncMessage(groupID: poll.groupId,
            pollID: poll.id, memberID: $0) }
        issue = model.currentIssue
        if removed {
            feedback = nil
        } else if case .acceptedPendingSync? = model.outcome, !pending {
            feedback = sync == nil || model.requiresReview ? nil : "Gespeichert."
        } else {
            feedback = model.message
        }

        let future = model.futureProgress
        let count = future.total > 0
            ? "\(future.answered) von \(future.total) beantwortet"
            : "Keine künftigen Termine"
        if model.isSaving {
            progress = count + " · Wird gespeichert"
        } else if !model.isCurrent {
            progress = count + " · Nur lesen"
        } else if model.needsStorageRetry {
            progress = count + " · Speicherung unklar"
        } else if issue != nil {
            progress = count + " · Nur lesen"
        } else if model.requiresReview {
            progress = count + " · Abgleich nötig"
        } else if model.hasChanges {
            progress = count + " · Entwurf"
        } else if pending {
            progress = count + " · Lokal gespeichert"
        } else if model.ballotBaseline != nil {
            progress = count + " · Gespeichert"
        } else {
            progress = count
        }
    }
}

struct MovieNightPollAnswerBar: View {
    @ObservedObject var model: MovieNightPollBallotModel
    let status: MovieNightPollAnswerStatus
    let contextIsCurrent: Bool
    @EnvironmentObject private var display: DisplaySettings
    @MovieNightTheme private var theme
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(spacing: 5) {
            Text(status.progress).font(textSize.isAccessibilitySize ? .footnote.weight(.medium) : .subheadline.weight(.medium))
                .monospacedDigit()
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(theme.text)
                .accessibilityHint("Für die Vollständigkeit zählen nur künftige Termine. Du kannst auch einzelne Antworten speichern.")
                .accessibilityIdentifier("movieNight.poll.progress")
            Button {
                Task { _ = await model.save() }
            } label: {
                VStack(spacing: 4) {
                    if model.isSaving { ProgressView().accessibilityHidden(true) }
                    Text(model.isSaving ? "Wird gesichert" : model.needsStorageRetry ? "Speicherung prüfen" : "Antworten speichern")
                        .font(textSize.isAccessibilitySize ? .body.bold() : .headline)
                        .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction(display)
            .disabled(!contextIsCurrent || !model.canSave)
            .accessibilityIdentifier("movieNight.poll.saveAnswers")
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }
}
