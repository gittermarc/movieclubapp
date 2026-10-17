internal import SwiftUI

/// Draft controls deliberately remain separate from submitted reviews and scores.
struct MovieRatingDraftStatusView: View {
    @ObservedObject var editor: RatingDraftEditor

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !editor.isAvailable {
                Label("Film nicht mehr verfügbar", systemImage: "film")
                Text("Ein vorhandener Entwurf bleibt erhalten. Er kann keinen Film wiederherstellen.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if editor.isBacklog {
                Text(MovieRatingEligibility.lockedUntilWatched.feedbackText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if editor.hasDraft {
                Label("Entwurf", systemImage: "square.and.pencil")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("rating.draft.status")
                Text("Der Entwurf bleibt lokal. Erst „Bewertung speichern“ gibt deine Bewertung ab.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if editor.needsConflictChoice {
                Text("Die abgegebene Bewertung hat sich inzwischen geändert.")
                    .font(.subheadline.weight(.semibold))
                Text("Du kannst deinen Entwurf fortsetzen. Mit „Aktuelle Bewertung laden“ verwirfst du diesen Entwurf und lädst die abgegebene Fassung.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Entwurf fortsetzen") { editor.continueDraft() }
                    .buttonStyle(.borderedProminent)
                    .disabled(!editor.isAvailable || editor.isBacklog)
                    .accessibilityIdentifier("rating.draft.continue")
                Button("Aktuelle Bewertung laden") { Task { await editor.loadCurrentRating() } }
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("rating.draft.loadCurrent")
            } else if editor.hasDraft {
                Button("Entwurf verwerfen", role: .destructive) {
                    Task { await editor.discardDraft() }
                }
                .font(.caption)
                .accessibilityIdentifier("rating.draft.discard")
            }

            if let error = editor.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
