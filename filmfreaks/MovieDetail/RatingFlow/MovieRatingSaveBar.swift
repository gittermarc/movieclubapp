internal import SwiftUI

/// The bottom inset follows the keyboard and stays outside the scrolling form.
struct MovieRatingSaveBar: View {
    @ObservedObject var editor: RatingDraftEditor
    let isContextCurrent: Bool
    let isBusy: Bool
    let feedbackText: String?
    let onSave: () -> Void
    var continuation: MovieRatingContinuationPresentation? = nil
    var onSaveAndContinue: (() -> Void)? = nil
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let feedbackText {
                Text(feedbackText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(feedbackText)
                    .accessibilityIdentifier("rating.flow.feedback")
            } else if let error = editor.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(error)
                    .accessibilityIdentifier("rating.editor.error")
            } else if editor.hasPendingChanges {
                Text("Entwurf noch nicht abgegeben")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let continuation {
                Text(continuation.progressText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rating.continuation.remaining")
            }
            if dynamicTypeSize.isAccessibilitySize {
                verticalActions
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        saveButton.fixedSize(horizontal: true, vertical: false)
                        continuationButton.fixedSize(horizontal: true, vertical: false)
                    }
                    .frame(maxWidth: .infinity)
                    verticalActions
                }
            }
        }
        .frame(maxWidth: 660)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }

    private var verticalActions: some View {
        VStack(spacing: 8) { saveButton; continuationButton }
    }

    private var saveButton: some View {
        Button(action: onSave) {
                HStack(spacing: 8) {
                    if editor.isSaving { AppearanceSaveProgress() }
                    Text(editor.isSaving ? "Wird gespeichert" : "Bewertung speichern")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearancePrimaryAction()
            .disabled(!isContextCurrent || !editor.canSubmit || isBusy)
            .accessibilityIdentifier("rating.editor.save")
    }

    @ViewBuilder
    private var continuationButton: some View {
        if let continuation, let onSaveAndContinue {
            Button(action: onSaveAndContinue) {
                Text(continuation.actionTitle)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .appearanceSecondaryAction()
            .disabled(!isContextCurrent || !editor.canSubmit || isBusy)
            .accessibilityLabel(continuation.actionTitle)
            .accessibilityHint("Speichert nur diesen Beitrag. Öffnet den nächsten passenden Film erst nach erfolgreichem Speicher- und Editorabschluss.")
            .accessibilityIdentifier("rating.editor.saveAndContinue")
        }
    }
}

/// Read inside the label so a themed style can supply the actual foreground.
private struct AppearanceSaveProgress: View {
    @Environment(\.appearanceActionInk) private var actionInk

    var body: some View {
        ProgressView().tint(actionInk ?? .white)
    }
}
