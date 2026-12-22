import Foundation
internal import SwiftUI

struct YearInReviewCardEditorView: View {
    let editor: YearInReviewCardEditor
    let preview: YearInReviewPreviewControls
    let onToggle: (YearInReviewCardOption, Bool) -> Void
    let onClose: () -> Void

    var body: some View {
        ScrollView {
            YearInReviewCardEditorPage(editor: editor, preview: preview, onToggle: onToggle, onClose: onClose)
                .yearInReviewFootprint(.page)
                .appSectionReadableWidth(maximum: 760)
                .padding()
        }
        // Only a completed preview or a return to editing starts at the top.
        .id(preview.state.result != nil)
        .yearInReviewAppSurface()
        .accessibilityIdentifier("yearInReview.card.scroll")
        .accessibilityAction(.escape) {
            switch preview.state {
            case .rendering, .ready: preview.discard()
            case .idle, .failed: onClose()
            }
        }
    }
}

struct YearInReviewCardEditorPage: View {
    let editor: YearInReviewCardEditor
    let preview: YearInReviewPreviewControls
    let onToggle: (YearInReviewCardOption, Bool) -> Void
    let onClose: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            if let result = preview.state.result {
                VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
                    YearInReviewPreviewView(result: result, onEdit: preview.discard)
                    if let sharing = preview.sharing {
                        YearInReviewShareButton(ticket: sharing.ticket, session: sharing.session)
                    }
                    readback(result.text)
                    close
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("yearInReview.card.previewContent")
                .yearInReviewFootprint(.previewContent)
            } else {
                close
                StatsDashboardCard(title: YearInReviewCardText.heading(for: editor.content)) {
                    Text("Wähle bis zu drei Highlights. Du kannst auch alle abwählen.")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                    ForEach(YearInReviewCardOption.allCases, id: \.self) { option in
                        YearInReviewDivider()
                        YearInReviewCardEditorChoice(option: option, editor: editor, onToggle: onToggle)
                    }
                    if editor.isSelected(.title), let cover = preview.cover {
                        YearInReviewDivider()
                        YearInReviewCoverToggle(control: cover)
                    }
                }
                YearInReviewGeometryPicker(selection: preview.geometry, choose: preview.setGeometry)
                YearInReviewPreviewAction(controls: preview) { onToggle(.title, false) }
                readback(YearInReviewCardText.plainText(for: editor.content))
            }
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var close: some View {
        Button(action: onClose) {
            Text("Zurück zum Rückblick")
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearanceSecondaryAction()
        .accessibilityHint("Verwirft deine Auswahl und die Vorschau.")
        .accessibilityIdentifier("yearInReview.card.close")
        .yearInReviewFootprint(.close)
    }

    private func readback(_ text: String) -> some View {
        StatsDashboardCard(title: "Text der Karte") {
            Text(verbatim: text)
                .font(.body)
                .foregroundStyle(theme.text)
                .lineSpacing(displaySettings.metrics.compactRowVerticalPadding)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.disabled)
                .accessibilityLabel(Text(verbatim: text))
                .accessibilityIdentifier("yearInReview.card.text")
                .yearInReviewFootprint(.readback)
        }
    }
}
