//
//  StatsView+Cards.Ratings.swift
//  filmfreaks
//
//  Ratings-related cards for StatsView.
//

internal import SwiftUI

extension StatsView {

    var ratingsPerPersonCard: some View {
        StatsDashboardCard(title: "Bewertungen pro Person", systemImage: "person.3.sequence.fill") {
            VStack(alignment: .leading, spacing: 10) {
                if currentUsers.isEmpty {
                    Text("Noch keine Mitglieder in der Filmgruppe.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    let totalMovies = filteredMovies.count
                    let denom = max(1, totalMovies)

                    VStack(alignment: .leading, spacing: 10) {

                        StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                            if totalMovies == 0 {
                                Text("Im aktuellen Filter gibt es keine Filme.")
                                    .font(.caption)
                                    .foregroundStyle(statsTheme.metadata)
                            } else {
                                Text("Bezogen auf \(totalMovies) Filme im aktuellen Filter.")
                                    .font(.caption)
                                    .foregroundStyle(statsTheme.metadata)
                            }

                            if !activeReviewerNamesSet.isEmpty {
                                Text("\(activeReviewerNamesSet.count) aktiv")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 5)
                                    .background(statsTheme.chip)
                                    .clipShape(Capsule())
                            }
                        }

                        VStack(spacing: 10) {
                            ForEach(currentUsers) { user in
                                let stats = statsForUser(user)
                                let progress = Double(stats.movieCount) / Double(denom)
                                let missing = max(0, totalMovies - stats.movieCount)

                                VStack(alignment: .leading, spacing: 10) {
                                    VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(user.name)
                                                .font(.subheadline.weight(.semibold))

                                            StatsWrappingLayout(spacing: displaySettings.metrics.chipContentSpacing, direction: layoutDirection) {
                                                Text("\(stats.movieCount)/\(totalMovies) Filme")
                                                    .font(.caption)
                                                    .foregroundStyle(statsTheme.metadata)

                                                Text("• \(stats.ratingsCount) Beiträge")
                                                    .font(.caption)
                                                    .foregroundStyle(statsTheme.metadata)

                                                if missing > 0 && totalMovies > 0 {
                                                    Text("• \(missing) fehlen")
                                                        .font(.caption)
                                                        .foregroundStyle(statsTheme.metadata)
                                                }
                                            }
                                        }

                                        if let avg = stats.averageRating {
                                            Text(String(format: "%.1f", avg))
                                                .font(.headline)
                                                .monospacedDigit()
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(statsTheme.palette?.softAccent ?? displaySettings.tintSoftBackground)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                        } else {
                                            Text("–")
                                                .font(.headline)
                                                .foregroundStyle(statsTheme.metadata)
                                        }
                                    }

                                    if stats.numericRatingsCount != stats.ratingsCount {
                                        Text("\(stats.numericRatingsCount) Beiträge mit Zahlenwertung")
                                            .font(.caption)
                                            .foregroundStyle(statsTheme.metadata)
                                    }

                                    ProgressView(value: progress)
                                        .tint(statsTheme.palette?.accent ?? displaySettings.tintColor)

                                    VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                                        Text("Bewertungsabdeckung: \(String(format: "%.0f", progress * 100))%")
                                            .font(.caption)
                                            .foregroundStyle(statsTheme.metadata)

                                        if totalMovies > 0 && stats.movieCount == totalMovies {
                                            Text("Komplett")
                                                .font(.caption2.weight(.semibold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 5)
                                                .background(statsTheme.badge(.green))
                                                .clipShape(Capsule())
                                        } else if stats.ratingsCount == 0 {
                                            Text("Noch nichts bewertet")
                                                .font(.caption2.weight(.semibold))
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 5)
                                                .background(statsTheme.badge(.orange))
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: statsTheme.palette == nil ? 16 : displaySettings.cardCornerRadius)
                                        .fill(statsTheme.inset)
                                )
                            }
                        }
                    }
                }
            }
        }
    }
}
