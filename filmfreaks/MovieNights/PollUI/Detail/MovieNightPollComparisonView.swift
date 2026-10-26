internal import SwiftUI

struct MovieNightPollComparisonView: View {
    let comparison: MovieNightPollComparison
    let now: Date
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalClass

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Termine vergleichen").font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text("Eine Terminpräferenz ist noch keine Zusage für einen festgelegten Filmabend.")
                .font(.callout).foregroundStyle(.secondary)
            if sizeClass == .regular && verticalClass != .compact && !textSize.isAccessibilitySize {
                ViewThatFits(in: .horizontal) {
                    matrix.fixedSize(horizontal: true, vertical: false)
                    cards
                }
            } else { cards }
            if let evaluation = comparison.evaluation, !evaluation.ignoredMembers.isEmpty {
                Text("\(evaluation.ignoredMembers.count) Antworten sind nicht eindeutig lesbar und werden als offen gezählt. Die ursprünglichen Daten bleiben erhalten.")
                    .font(.callout).foregroundStyle(.secondary)
            }
            if comparison.historicalMemberCount > 0 {
                Text("Antworten von \(comparison.historicalMemberCount) früheren Mitgliedern bleiben gespeichert und zählen nicht zur aktuellen Gruppe.")
                    .font(.callout).foregroundStyle(.secondary)
            }
        }
        .accessibilityIdentifier("movieNight.poll.comparison")
    }

    private var orderedOptions: [MovieNightPollDateOption] {
        comparison.evaluation?.options.map(\.option) ?? comparison.content.options
    }

    private var matrix: some View {
        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
            GridRow {
                Text("Mitglied / Termin").font(.subheadline.bold()).frame(width: 140, alignment: .leading)
                ForEach(orderedOptions) { option in
                    VStack(alignment: .leading, spacing: 4) {
                        dateLabel(option)
                        totals(option)
                    }.frame(width: 160, alignment: .leading)
                }
            }
            ForEach(comparison.members) { member in
                GridRow {
                    Text(member.name).font(.subheadline.bold()).frame(width: 140, alignment: .leading)
                    ForEach(orderedOptions) { option in
                        Text(MovieNightPollComparison.label(comparison.decision(memberID: member.id, optionID: option.id)))
                            .frame(width: 160, alignment: .leading).frame(minHeight: 44, alignment: .leading)
                            .accessibilityLabel("\(member.name), \(dateText(option)): \(MovieNightPollComparison.label(comparison.decision(memberID: member.id, optionID: option.id)))")
                    }
                }
            }
        }
        .accessibilityIdentifier("movieNight.poll.matrix")
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(orderedOptions) { option in
                VStack(alignment: .leading, spacing: 10) {
                    dateLabel(option)
                    totals(option)
                    ForEach(comparison.members) { member in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(member.name).fontWeight(.medium)
                            Text(MovieNightPollComparison.label(comparison.decision(memberID: member.id, optionID: option.id)))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .accessibilityElement(children: .combine)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14).movieNightCardSurface()
                .accessibilityIdentifier("movieNight.poll.option.\(option.id.uuidString)")
            }
        }
        .accessibilityIdentifier("movieNight.poll.cards")
    }

    private func dateLabel(_ option: MovieNightPollDateOption) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(dateText(option)).font(.headline).fixedSize(horizontal: false, vertical: true)
            if option.startDate < now { Text("Inzwischen vergangen").font(.caption).foregroundStyle(.secondary) }
        }
    }

    @ViewBuilder private func totals(_ option: MovieNightPollDateOption) -> some View {
        if let count = comparison.evaluation?.options.first(where: { $0.option.id == option.id }) {
            Text(MovieNightPollComparison.summary(count)).font(.callout)
            Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                .font(.caption).foregroundStyle(.secondary)
        } else {
            Text("Auswertung für diese Daten nicht verfügbar").font(.callout).foregroundStyle(.secondary)
        }
    }

    private func dateText(_ option: MovieNightPollDateOption) -> String {
        MovieNightPollComparison.dateLabel(option)
    }
}
