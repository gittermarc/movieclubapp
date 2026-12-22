internal import SwiftUI

/// Draft controls deliberately remain separate from submitted reviews and scores.
struct MovieRatingDraftStatusView: View {
    @ObservedObject var editor: RatingDraftEditor
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance
    @MovieDetailAccessibility private var accessibility

    private var hasStatus: Bool {
        !editor.isAvailable || editor.isBacklog || editor.hasDraft ||
            editor.needsConflictChoice || editor.errorMessage != nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !editor.isAvailable {
                Label("Film nicht mehr verfügbar", systemImage: "film")
                    .foregroundStyle(theme.text)
                Text("Ein vorhandener Entwurf bleibt erhalten. Er kann keinen Film wiederherstellen.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            } else if editor.isBacklog {
                Text(MovieRatingEligibility.lockedUntilWatched.feedbackText)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            if editor.hasDraft {
                Label("Entwurf", systemImage: "square.and.pencil")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.palette?.accent ?? .secondary)
                    .accessibilityIdentifier("rating.draft.status")
                Text("Der Entwurf bleibt lokal. Erst „Bewertung speichern“ gibt deine Bewertung ab.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
            }

            if editor.needsConflictChoice {
                Text("Die abgegebene Bewertung hat sich inzwischen geändert.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                Text("Du kannst deinen Entwurf fortsetzen. Mit „Aktuelle Bewertung laden“ verwirfst du diesen Entwurf und lädst die abgegebene Fassung.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                Button("Entwurf fortsetzen") { editor.continueDraft() }
                    .appearancePrimaryAction()
                    .disabled(!editor.isAvailable || editor.isBacklog)
                    .accessibilityIdentifier("rating.draft.continue")
                Button("Aktuelle Bewertung laden") { Task { await editor.loadCurrentRating() } }
                    .appearanceSecondaryAction()
                    .accessibilityIdentifier("rating.draft.loadCurrent")
            } else if editor.hasDraft {
                Button(role: .destructive) {
                    Task { await editor.discardDraft() }
                } label: {
                    HStack(spacing: 6) {
                        if let palette = theme.palette {
                            Image(systemName: "trash").foregroundStyle(.red).accessibilityHidden(true)
                            Text("Entwurf verwerfen").foregroundStyle(palette.text)
                        } else {
                            Text("Entwurf verwerfen")
                        }
                    }
                    .frame(minHeight: 44)
                }
                .font(.caption)
                .accessibilityIdentifier("rating.draft.discard")
            }

            if let error = editor.errorMessage {
                MovieDetailWarningLabel(message: error)
                    .font(.caption)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(theme.palette == nil || !hasStatus ? 0 : appearance?.settings.metrics.cardPadding ?? 12)
        .background {
            if hasStatus, let palette = theme.palette {
                let shape = RoundedRectangle(cornerRadius: appearance?.settings.cardCornerRadius ?? 12,
                                             style: .continuous)
                shape.fill(MovieRatingCardStyle.surface(.thinMaterial, accessibility: accessibility, palette: palette))
                    .overlay {
                        shape.strokeBorder(MovieRatingCardStyle.border(
                            tint: palette.accent, accessibility: accessibility,
                            emphasized: editor.needsConflictChoice, palette: palette
                        ), lineWidth: accessibility.increasedContrast ? 2 : 1)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}
