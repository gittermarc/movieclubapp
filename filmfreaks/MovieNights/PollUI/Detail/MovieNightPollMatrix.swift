import Foundation
internal import SwiftUI

/// The response detail passes chronological columns. The separate decision
/// workflow keeps its existing ranked order.
struct MovieNightPollMatrix: View {
    let comparison: MovieNightPollComparison
    let times: MovieNightPollTimes
    let options: [MovieNightPollDateOption]
    let now: Date
    @MovieNightTheme private var theme

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                Text("Mitglied / Termin").font(.subheadline.bold()).frame(width: 132, alignment: .leading)
                ForEach(options) { option in
                    VStack(alignment: .leading, spacing: 4) {
                        MovieNightPollTimeText(time: times.label(for: option)).font(.headline)
                        if option.startDate <= now { Text("Inzwischen vergangen").font(.caption) }
                        if let count = comparison.counts[option.id] {
                            Text(MovieNightPollComparison.savedTotals(count)).font(.callout)
                            Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                                .font(.caption).foregroundStyle(theme.metadata)
                        } else {
                            Text("Auswertung nicht verfügbar").font(.callout)
                        }
                    }
                    .frame(width: 166, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }
            ForEach(comparison.members) { member in
                GridRow {
                    Text(comparison.displayName(member)).font(.subheadline.bold())
                        .frame(width: 132, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(options) { option in
                        let label = comparison.savedLabel(memberID: member.id, optionID: option.id)
                        Text(label)
                            .frame(width: 166, alignment: .leading).frame(minHeight: 44, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityLabel("\(comparison.displayName(member)), \(times.label(for: option).accessibilityLabel)")
                            .accessibilityValue(label)
                            .accessibilityIdentifier("movieNight.poll.matrixCell.\(option.id.uuidString).\(member.id.uuidString)")
                    }
                }
            }
        }
    }
}

struct MovieNightPollComparisonNotes: View {
    let comparison: MovieNightPollComparison
    @MovieNightTheme private var theme

    var body: some View {
        if !comparison.ignored.isEmpty {
            Text("Nicht eindeutig lesbare Antworten von \(comparison.ignored.count) Mitgliedern werden als offen gezählt. Die Originaldaten bleiben erhalten.")
                .font(.callout).foregroundStyle(theme.metadata).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.poll.ignored")
        }
        if comparison.historicalMemberCount > 0 {
            Text("Antworten von \(comparison.historicalMemberCount) früheren Mitgliedern bleiben gespeichert und zählen nicht zur aktuellen Gruppe.")
                .font(.callout).foregroundStyle(theme.metadata).fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("movieNight.poll.history")
        }
    }
}
