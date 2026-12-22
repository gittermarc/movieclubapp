//
//  StatsView+Cards.HealthAndTrends.swift
//  filmfreaks
//
//  Group Health and Trends cards for StatsView.
//

internal import SwiftUI
internal import Charts

extension StatsView {

    var groupHealthCard: some View {
        StatsDashboardCard(title: "Bewertungsbeteiligung", systemImage: "heart.text.square") {
            VStack(alignment: .leading, spacing: 12) {

                let members = memberNames
                let membersCount = members.count
                let activeCount = activeReviewersCount
                let unrated = unratedMoviesCount

                StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                    Label("\(membersCount) Mitglieder", systemImage: "person.2.fill")
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(statsTheme.chip)
                        .clipShape(Capsule())

                    Label("\(activeCount) aktiv", systemImage: "bolt.fill")
                        .font(.caption)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(statsTheme.chip)
                        .clipShape(Capsule())

                    if unrated > 0 {
                        Label("\(unrated) unbewertet", systemImage: "exclamationmark.circle.fill")
                            .font(.caption)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(statsTheme.badge(.orange))
                            .clipShape(Capsule())
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Aktivität")
                        .font(.subheadline.weight(.semibold))

                    if membersCount == 0 {
                        Text("Keine Mitglieder in der Gruppe.")
                            .font(.subheadline)
                            .foregroundStyle(statsTheme.metadata)
                    } else {
                        let activity = Double(activeCount) / Double(max(1, membersCount))
                        ProgressView(value: activity)
                            .tint(statsTheme.palette?.accent ?? displaySettings.tintColor)

                        Text("\(activeCount) von \(membersCount) Mitgliedern haben im Zeitraum mindestens einmal bewertet (\(String(format: "%.0f", activity * 100))%).")
                            .font(.caption)
                            .foregroundStyle(statsTheme.metadata)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Bewertungsabdeckung")
                        .font(.subheadline.weight(.semibold))

                    let cov = Double(ratedMoviesCount) / Double(max(1, filteredMovies.count))
                    ProgressView(value: cov)
                        .tint(statsTheme.palette?.accent ?? displaySettings.tintColor)

                    Text("\(ratedMoviesCount) von \(filteredMovies.count) Filmen haben mindestens eine Bewertung (\(String(format: "%.0f", cov * 100))%).")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Alle haben bewertet")
                        .font(.subheadline.weight(.semibold))

                    if activeReviewerNamesSet.isEmpty {
                        Text("Noch keine Bewertungen im ausgewählten Zeitraum.")
                            .font(.subheadline)
                            .foregroundStyle(statsTheme.metadata)
                    } else {
                        let allActive = moviesRatedByAllActiveMembersCount
                        let pActive = Double(allActive) / Double(max(1, filteredMovies.count))

                        ProgressView(value: pActive)
                            .tint(statsTheme.palette?.accent ?? displaySettings.tintColor)

                        Text("\(allActive) von \(filteredMovies.count) Filmen wurden von allen aktiven Mitgliedern bewertet (\(String(format: "%.0f", pActive * 100))%).")
                            .font(.caption)
                            .foregroundStyle(statsTheme.metadata)

                        if membersCount > 0 && Set(members).count != activeReviewerNamesSet.count {
                            let allMembers = moviesRatedByAllMembersCount
                            let pMembers = Double(allMembers) / Double(max(1, filteredMovies.count))

                            Text("Strenger gemessen an allen Mitgliedern: \(allMembers) Filme (\(String(format: "%.0f", pMembers * 100))%).")
                                .font(.caption2)
                                .foregroundStyle(statsTheme.metadata)
                        }
                    }
                }
            }
        }
    }

    var trendsCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsDashboardCard(title: "Trends", systemImage: "chart.xyaxis.line") {
            VStack(alignment: .leading, spacing: 12) {
                if monthTrends.isEmpty {
                    Text("Keine Daten im ausgewählten Zeitraum.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Filme pro Monat")
                            .font(.subheadline.weight(.semibold))

                        Chart(monthTrends) { item in
                            BarMark(
                                x: .value("Monat", item.monthStart, unit: .month),
                                y: .value("Filme", item.movieCount)
                            )
                            .foregroundStyle(statsTheme.palette?.accent ?? Color.blue)
                        }
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                AxisGridLine()
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                                    .foregroundStyle(statsTheme.metadata)
                            }
                        }
                        .modifier(StatsVerticalAxis())
                        .frame(height: 160)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Ø Bewertung pro Monat")
                            .font(.subheadline.weight(.semibold))

                        Chart(monthTrends) { item in
                            if let average = item.averageRating {
                                LineMark(
                                    x: .value("Monat", item.monthStart, unit: .month),
                                    y: .value("Ø", average)
                                )
                                .foregroundStyle(statsTheme.palette?.text ?? Color.blue)
                                PointMark(
                                    x: .value("Monat", item.monthStart, unit: .month),
                                    y: .value("Ø", average)
                                )
                                .foregroundStyle(statsTheme.palette?.accent ?? Color.blue)
                            }
                        }
                        .chartYScale(domain: 0...10)
                        .chartXAxis {
                            AxisMarks(values: .automatic(desiredCount: 6)) { value in
                                AxisGridLine()
                                AxisValueLabel(format: .dateTime.month(.abbreviated))
                                    .foregroundStyle(statsTheme.metadata)
                            }
                        }
                        .modifier(StatsVerticalAxis())
                        .frame(height: 160)

                        Text("Tipp: Tippe einen Monat unten an, um die Filme als Liste zu öffnen.")
                            .font(.caption)
                            .foregroundStyle(statsTheme.metadata)
                    }

                    StatsMonthActions(entries: moviesPerMonth) { date in
                        presentDrilldown(.month(date), context: context)
                    }
                }
            }
        }
    }
}

private struct StatsVerticalAxis: ViewModifier {
    @MovieDetailTheme private var theme

    func body(content: Content) -> some View {
        content.chartYAxis {
            AxisMarks { _ in
                AxisGridLine()
                AxisValueLabel().foregroundStyle(theme.metadata)
            }
        }
    }
}
