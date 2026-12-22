internal import SwiftUI

struct MovieNightPollComparisonView: View {
    @MovieNightTheme private var theme
    let comparison: MovieNightPollComparison
    let times: MovieNightPollTimes
    let now: Date
    @Environment(\.dynamicTypeSize) private var textSize
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalClass

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Termine vergleichen").font(.title3.bold()).accessibilityAddTraits(.isHeader)
            Text("Eine Terminpräferenz ist noch keine Zusage für einen festgelegten Filmabend.")
                .font(.callout).foregroundStyle(theme.metadata)
            if sizeClass == .regular && verticalClass != .compact && !textSize.isAccessibilitySize {
                ViewThatFits(in: .horizontal) {
                    matrix.fixedSize(horizontal: true, vertical: false)
                    cards
                }
            } else { cards }
            MovieNightPollComparisonNotes(comparison: comparison)
        }
        .accessibilityIdentifier("movieNight.poll.comparison")
    }

    private var orderedOptions: [MovieNightPollDateOption] {
        comparison.evaluation?.options.map(\.option) ?? comparison.content.options
    }

    private var matrix: some View {
        MovieNightPollMatrix(comparison: comparison, times: times, options: orderedOptions, now: now)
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
                            Text(comparison.displayName(member)).fontWeight(.medium)
                            Text(comparison.savedLabel(memberID: member.id, optionID: option.id))
                                .foregroundStyle(theme.metadata)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(memberLabel(member, option: option))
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
            MovieNightPollTimeText(time: times.label(for: option)).font(.headline)
                .foregroundStyle(theme.palette?.accent ?? .primary)
            if option.startDate <= now { Text("Inzwischen vergangen").font(.caption).foregroundStyle(theme.metadata) }
        }
    }

    @ViewBuilder private func totals(_ option: MovieNightPollDateOption) -> some View {
        if let count = comparison.counts[option.id] {
            Text(MovieNightPollComparison.summary(count)).font(.callout)
            Text(count.isTied ? "Rang \(count.rank) · Gleichstand" : "Rang \(count.rank)")
                .font(.caption).foregroundStyle(theme.metadata)
        } else {
            Text("Auswertung für diese Daten nicht verfügbar").font(.callout).foregroundStyle(theme.metadata)
        }
    }

    private func memberLabel(_ member: User, option: MovieNightPollDateOption) -> String {
        let decision = comparison.savedLabel(memberID: member.id, optionID: option.id)
        return "\(comparison.displayName(member)), \(times.label(for: option).accessibilityLabel): \(decision)"
    }
}
