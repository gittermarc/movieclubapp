import Foundation
internal import SwiftUI

struct YearInReviewCardEditorChoice: View {
    let option: YearInReviewCardOption
    let editor: YearInReviewCardEditor
    let onToggle: (YearInReviewCardOption, Bool) -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieDetailAccessibility private var accessibility
    @MovieDetailTheme private var theme

    private var selected: Bool { editor.isSelected(option) }
    private var blocked: Bool { !selected && editor.isAtLimit }
    private var secondary: Color { accessibility.increasedContrast ? theme.text : theme.metadata }

    var body: some View {
        if editor.isAvailable(option) {
            if option == .title, let title = editor.titleCandidate {
                Text(verbatim: title)
                    .font(.body.weight(.semibold))
                    .textSelection(.disabled)
                    .accessibilityIdentifier("yearInReview.card.titleCandidate")
                Text("Wenn du den Titel auswählst, steht er auf der Karte. Das kann etwas Persönliches verraten.")
                    .font(.subheadline)
                    .foregroundStyle(secondary)
                    .accessibilityIdentifier("yearInReview.card.titleHint")
            }
            if blocked {
                Text("Drei Highlights gewählt. Wähle zuerst eines ab, um ein anderes aufzunehmen.")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("yearInReview.card.limit")
            }
            button
        } else {
            Text(verbatim: unavailable)
                .font(.subheadline)
                .foregroundStyle(secondary)
                .accessibilityIdentifier(identifier + ".unavailable")
        }
    }

    private var button: some View {
        Button {
            onToggle(option, !selected)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: displaySettings.metrics.cardInnerSpacing) {
                if !textSize.isAccessibilitySize {
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: displaySettings.metrics.compactRowVerticalPadding) {
                    Text(verbatim: label)
                        .font(.body.weight(selected ? .bold : .regular))
                    if textSize.isAccessibilitySize {
                        Text(verbatim: status)
                            .font(.subheadline)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .modifier(YearInReviewChoice(selected: selected))
        .disabled(blocked)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityValue(Text(verbatim: status))
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityHint(Text(verbatim: hint))
        .accessibilityIdentifier(identifier)
        .yearInReviewFootprint(.option(option))
    }

    private var status: String { selected ? "Auf der Karte" : "Nicht auf der Karte" }

    private var hint: String {
        if blocked { return "Wähle zuerst ein anderes Highlight ab." }
        if selected { return "Entfernt dieses Highlight von der Karte." }
        if option == .title, let title = editor.titleCandidate {
            return "„\(title)“ wird auf der Karte sichtbar. Das kann etwas Persönliches verraten."
        }
        return "Fügt dieses Highlight zur Karte hinzu."
    }

    private var label: String {
        switch option {
        case .month: return "Stärkster Monat"
        case .genre: return "Häufigstes Genre"
        case .average: return "Durchschnittsnote"
        case .title: return "Spitzenfilm"
        }
    }

    private var identifier: String {
        switch option {
        case .month: return "yearInReview.card.month"
        case .genre: return "yearInReview.card.genre"
        case .average: return "yearInReview.card.average"
        case .title: return "yearInReview.card.title"
        }
    }

    private var unavailable: String {
        let own = editor.perspective == .personal
        switch option {
        case .month: return "Kein Monat führt allein."
        case .genre: return "Kein Genre führt allein oder es fehlen Genreangaben."
        case .average:
            return own
                ? "Für deine Durchschnittsnote brauchst du mindestens drei Filme mit eigener Note."
                : "Für die Durchschnittsnote braucht ihr mindestens drei Mitglieder mit Note und mindestens drei Filme mit Note."
        case .title:
            return own
                ? "Für den Titel brauchst du mindestens zwei Filme mit eigener Note und einen eindeutigen Spitzenfilm mit lesbarem Titel."
                : "Für den Titel braucht ihr einen eindeutigen Spitzenfilm mit lesbarem Titel und mindestens zwei Stimmen in seiner Filmwertung."
        }
    }
}
