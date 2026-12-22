import Foundation
internal import SwiftUI

struct YearInReviewCoverToggle: View {
    let control: YearInReviewCoverControl
    @Environment(\.dynamicTypeSize) private var size
    @MovieDetailTheme private var theme

    private var hint: String {
        if control.available {
            return "Das Cover verrät, um welchen Film es geht. Es wird nur aus den lokalen Bildern übernommen."
        }
        if control.selected {
            return "Die Freigabe für dieses Filmcover ist entfallen. Schalte es aus, um den Kinosaal zu wählen."
        }
        return "Für dieses Cover fehlt die Freigabe zur Weitergabe. Der Kinosaal bleibt dein Motiv."
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let layout = size.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 12))
            layout {
                Text("Filmcover hinzufügen")
                    .font(.body.weight(.medium))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityHidden(true)
                Toggle("Filmcover hinzufügen", isOn: Binding(
                    get: { control.selected }, set: { control.set($0) }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
                .accessibilityLabel("Filmcover hinzufügen")
                .accessibilityIdentifier("yearInReview.card.cover")
                .disabled(!control.available && !control.selected)
                .frame(minWidth: 44, minHeight: 44)
                .yearInReviewFootprint(.previewAction("cover"))
            }
            Text(verbatim: hint)
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("yearInReview.card.coverHint")
                .yearInReviewFootprint(.coverHint)
        }
        .padding(.vertical, 6)
    }
}
