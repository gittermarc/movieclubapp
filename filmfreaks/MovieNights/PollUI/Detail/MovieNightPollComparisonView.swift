import Foundation
internal import SwiftUI

/// One ranked card per option. Expanding names is independent of choosing a date.
struct MovieNightPollComparisonView: View {
    let comparison: MovieNightPollComparison
    let times: MovieNightPollTimes
    let now: Date
    let selectedOptionID: UUID?
    let canSelect: Bool
    let choose: (UUID) -> Void
    @State private var expanded = Set<UUID>()
    @EnvironmentObject private var display: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: display.metrics.cardInnerSpacing) {
            if let evaluation = comparison.evaluation {
                ForEach(evaluation.options, id: \.option.id) { count in
                    let id = count.option.id
                    MovieNightPollDecisionCard(comparison: comparison, count: count,
                        time: times.label(for: count.option), selected: selectedOptionID == id,
                        isPast: count.option.startDate <= now, canSelect: canSelect,
                        expanded: disclosure(for: id), choose: { choose(id) })
                        .id(id)
                }
                MovieNightPollComparisonNotes(comparison: comparison)
            } else {
                Text("Die gespeicherten Stimmen können gerade nicht ausgewertet werden.")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("movieNight.poll.comparison")
    }

    private func disclosure(for id: UUID) -> Binding<Bool> {
        Binding(get: { expanded.contains(id) }, set: { value in
            if value { expanded.insert(id) }
            else { expanded.remove(id) }
        })
    }
}
