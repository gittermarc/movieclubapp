internal import SwiftUI

/// The bottom inset follows the keyboard and stays outside the scrolling form.
struct MovieRatingSaveBar: View {
    @ObservedObject var editor: RatingDraftEditor
    let isContextCurrent: Bool
    let isBusy: Bool
    let feedbackText: String?
    let onSave: () -> Void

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
            Button(action: onSave) {
                HStack(spacing: 8) {
                    if editor.isSaving { ProgressView().tint(.white) }
                    Text(editor.isSaving ? "Wird gespeichert" : "Bewertung speichern")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!isContextCurrent || !editor.canSubmit || isBusy)
            .accessibilityIdentifier("rating.editor.save")
        }
        .frame(maxWidth: 660)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}
