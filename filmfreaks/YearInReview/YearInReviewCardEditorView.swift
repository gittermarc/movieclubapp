import Foundation
internal import SwiftUI

struct YearInReviewCardEditorView: View {
    let editor: YearInReviewCardEditor
    let onToggle: (YearInReviewCardOption, Bool) -> Void
    let onClose: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        ScrollView {
            YearInReviewCardEditorPage(editor: editor, onToggle: onToggle, onClose: onClose)
                .appSectionReadableWidth(maximum: 760)
                .padding()
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityIdentifier("yearInReview.card.scroll")
        .accessibilityAction(.escape) { onClose() }
    }
}

/// Intrinsic content for the scroll view and isolated layout checks.
/// Selection lives on the opening's owner. This page never keeps a draft of its own.
struct YearInReviewCardEditorPage: View {
    let editor: YearInReviewCardEditor
    let onToggle: (YearInReviewCardOption, Bool) -> Void
    let onClose: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            Button(action: onClose) {
                Text("Zurück zum Rückblick")
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityHint("Verwirft deine Auswahl.")
            .accessibilityIdentifier("yearInReview.card.close")

            StatsDashboardCard(title: YearInReviewCardText.heading(for: editor.content)) {
                Text("Wähle bis zu drei Highlights. Du kannst auch alle abwählen.")
                    .font(.subheadline)
                ForEach(YearInReviewCardOption.allCases, id: \.self) { option in
                    Divider()
                    YearInReviewCardEditorChoice(option: option, editor: editor, onToggle: onToggle)
                }
            }

            YearInReviewCardEditorText(content: editor.content)
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The entire readback, including its VoiceOver label, comes from the approved value.
private struct YearInReviewCardEditorText: View {
    let content: YearInReviewCardContent
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        let text = YearInReviewCardText.plainText(for: content)
        StatsDashboardCard(title: "Text der Karte") {
            Text(verbatim: text)
                .font(.body)
                .lineSpacing(displaySettings.metrics.compactRowVerticalPadding)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.disabled)
                .accessibilityLabel(Text(verbatim: text))
                .accessibilityIdentifier("yearInReview.card.text")
        }
    }
}
