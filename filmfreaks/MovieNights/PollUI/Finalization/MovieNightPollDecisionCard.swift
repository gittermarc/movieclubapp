import Foundation
internal import SwiftUI

nonisolated extension MovieNightPollCount {
    var decisionRank: String {
        if isTied { return "Rang \(rank) · Gleichstand" }
        return rank == 1 ? "Rang 1 · Passt am besten" : "Rang \(rank)"
    }

    func decisionValue(selected: Bool, past: Bool) -> String {
        let selection = selected ? "Ausgewählt" : "Nicht ausgewählt"
        let status = past ? " · Inzwischen vergangen" : ""
        return selection + " · " + decisionRank + " · " + MovieNightPollComparison.savedTotals(self) + status
    }
}

struct MovieNightPollDecisionCard: View {
    let comparison: MovieNightPollComparison
    let count: MovieNightPollCount
    let time: MovieNightPollTimeLabel
    let selected: Bool
    let isPast: Bool
    let canSelect: Bool
    @Binding var expanded: Bool
    let choose: () -> Void
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button(action: choose) {
                VStack(alignment: .leading, spacing: 7) {
                    heading
                    if let secondary = time.secondary {
                        Text(secondary).font(.callout)
                    }
                    Text(count.decisionRank)
                        .font(count.rank == 1 ? .subheadline.bold() : .subheadline)
                    if isPast {
                        Text("Inzwischen vergangen · nicht mehr wählbar").font(.callout.weight(.medium))
                    }
                }
                .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .movieNightChoiceButton(selected, standardTint: display.tintColor)
            .disabled(!canSelect || isPast)
            .accessibilityLabel(time.accessibilityLabel)
            .accessibilityValue(count.decisionValue(selected: selected, past: isPast))
            .accessibilityHint(isPast ? "Dieser Termin ist vergangen." : "Wählt diesen Termin zur Prüfung aus.")
            .accessibilityIdentifier("movieNight.poll.finalize.option." + count.option.id.uuidString)
            .movieNightAnswerCenter(count.option.id)
            MovieNightPollSavedDisclosure(comparison: comparison, option: count.option, time: time,
                isExpanded: $expanded, tracksPosition: false, forDecision: true)
                .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(display.metrics.cardPadding)
        .movieNightCardSurface()
    }

    private var heading: some View {
        let layout = textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 8))
        return layout {
            MovieNightPollCalendarStamp(time: time)
                .frame(maxWidth: .infinity, alignment: .leading)
            if textSize.isAccessibilitySize {
                Label(selected ? "Ausgewählt" : "Nicht ausgewählt",
                      systemImage: selected ? "checkmark.circle.fill" : "circle")
                    .font(.subheadline.bold())
            } else {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.title2).accessibilityHidden(true)
            }
        }
    }
}
