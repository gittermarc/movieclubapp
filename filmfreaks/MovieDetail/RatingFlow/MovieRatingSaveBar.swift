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
    @MovieDetailTheme private var theme

    var body: some View {
        ViewThatFits(in: .vertical) {
            bar(compact: false).fixedSize(horizontal: false, vertical: true)
            bar(compact: true)
        }
        .frame(maxWidth: .infinity)
        .modifier(MovieRatingBarSurface(material: .bar, edge: .top))
    }

    /// Only the presentation of this inset can adapt to a short keyboard viewport.
    /// The text editor and its bindings stay in the original scrolling form.
    private func bar(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 8) {
            if let feedbackText {
                Text(feedbackText)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .lineLimit(compact ? 1 : 3)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(feedbackText)
                    .accessibilityIdentifier("rating.flow.feedback")
            } else if let error = editor.errorMessage {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    if theme.palette != nil {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundStyle(.red).accessibilityHidden(true)
                    }
                    Text(error)
                        .foregroundStyle(theme.palette?.text ?? .red)
                        .lineLimit(compact ? 1 : 3)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityLabel(error)
                        .accessibilityIdentifier("rating.editor.error")
                }
                .font(.caption)
            } else if editor.hasPendingChanges && (!compact || continuation == nil) {
                Text("Entwurf noch nicht abgegeben")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .lineLimit(compact ? 1 : nil)
            }
            if let continuation {
                Text(compact ? shortProgress(continuation) : continuation.progressText)
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .lineLimit(compact ? 1 : nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(continuation.progressText)
                    .accessibilityIdentifier("rating.continuation.remaining")
            }
            if compact {
                VStack(spacing: 4) {
                    saveButton(compact: true)
                    continuationButton(compact: true)
                }
            } else if dynamicTypeSize.isAccessibilitySize {
                verticalActions
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        saveButton().fixedSize(horizontal: true, vertical: false)
                        continuationButton().fixedSize(horizontal: true, vertical: false)
                    }
                    .frame(maxWidth: .infinity)
                    verticalActions
                }
            }
        }
        .frame(maxWidth: 660)
        .padding(.horizontal, 16)
        .padding(.vertical, compact ? 4 : 10)
    }

    private var verticalActions: some View {
        VStack(spacing: 8) {
            saveButton()
            continuationButton()
        }
    }

    private func shortProgress(_ value: MovieRatingContinuationPresentation) -> String {
        value.remainingCount == 0 ? "Letzte Bewertung" : "Danach noch \(value.remainingCount)"
    }

    private func saveButton(compact: Bool = false) -> some View {
        let title = editor.isSaving ? "Wird gespeichert" : "Bewertung speichern"
        return Button(action: onSave) {
            HStack(spacing: 8) {
                if editor.isSaving { AppearanceSaveProgress() }
                if compact {
                    if !editor.isSaving { Text("Speichern").lineLimit(1) }
                } else {
                    Text(title).fixedSize(horizontal: false, vertical: true)
                }
            }
            .font(compact ? .callout.weight(.semibold) : .headline)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction()
        .disabled(!isContextCurrent || !editor.canSubmit || isBusy)
        .accessibilityLabel(title)
        .accessibilityIdentifier("rating.editor.save")
    }

    @ViewBuilder
    private func continuationButton(compact: Bool = false) -> some View {
        if let continuation, let onSaveAndContinue {
            Button(action: onSaveAndContinue) {
                Group {
                    if compact {
                        let last = continuation.remainingCount == 0
                        ViewThatFits(in: .horizontal) {
                            Text(continuation.actionTitle).fixedSize()
                            HStack(spacing: 4) {
                                Text("Sichern")
                                Image(systemName: last ? "checkmark.circle" : "arrow.right.circle")
                            }
                            .fixedSize()
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.down")
                                Image(systemName: last ? "checkmark.circle" : "arrow.right.circle")
                            }
                        }
                    } else {
                        Text(continuation.actionTitle).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(compact ? .callout.weight(.semibold) : .headline)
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
