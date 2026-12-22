//
//  StatsView+Cards.Leaderboards.swift
//  filmfreaks
//
//  Leaderboard-style cards for StatsView.
//

internal import SwiftUI

extension StatsView {

    var genresCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsDashboardCard(title: "Genres", systemImage: "square.stack.3d.up") {
            VStack(alignment: .leading, spacing: 10) {
                if genresDisplaySource.isEmpty {
                    Text("Keine Genres im ausgewählten Zeitraum/Ort.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    let totalMovies = max(filteredMovies.count, 1)
                    let top = Array(genresDisplaySource.prefix(9))
                    let rest = Array(genresDisplaySource.dropFirst(9))
                    let maxCount = max(top.map(\.count).max() ?? 1, 1)

                    Text("Eure Top-Genres")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)

                    VStack(spacing: 8) {
                        ForEach(Array(top.enumerated()), id: \.element.genre) { index, entry in
                            Button {
                                genreChipTapped(entry.genre, context: context)
                            } label: {
                                genreLeaderboardRow(
                                    rank: index + 1,
                                    genre: entry.genre,
                                    count: entry.count,
                                    totalMovies: totalMovies,
                                    maxCount: maxCount
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("stats.genre.\(entry.genre)")
                        }
                    }
                    .transaction { $0.animation = nil }

                    if !rest.isEmpty {
                        DisclosureGroup("Mehr anzeigen (\(rest.count))") {
                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 95), spacing: 8)],
                                alignment: .leading,
                                spacing: 8
                            ) {
                                ForEach(rest.prefix(24), id: \.genre) { entry in
                                    Button {
                                        genreChipTapped(entry.genre, context: context)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(entry.genre)
                                                .font(.caption)
                                            Text("\(entry.count)")
                                                .font(.caption2)
                                                .foregroundStyle(statsTheme.metadata)
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(statsTheme.inset)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .transaction { $0.animation = nil }
                            .padding(.top, 6)
                        }
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                        .padding(.top, 2)
                    }

                    Text("Tippe ein Genre, um die passenden Filme im Zeitraum zu sehen.")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }
            }
        }
    }

    var actorsCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsActorsCardView(model: viewModel.actorsModel, inputs: statsRefreshInputs,
            totalMovies: filteredMovies.count, collapsedCount: collapsedActorsCount,
            expandedCount: expandedActorsCount, showAll: $showAllActors,
            isExpanded: $actorsDisclosureExpanded, isShowingDetails: showingActorSheet,
            onSelect: { actorChipTapped($0, context: context) }) { rank, entry, total, maximum, popularity in
                actorLeaderboardRow(rank: rank, entry: entry, totalMovies: total,
                    maxCount: maximum, popularity: popularity)
            }
    }

    var locationsCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsDashboardCard(title: "Orte", systemImage: "mappin.and.ellipse") {
            VStack(alignment: .leading, spacing: 10) {
                if moviesByLocation.isEmpty {
                    Text("Keine Filme im ausgewählten Zeitraum.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    let totalMovies = max(filteredMovies.count, 1)
                    let top = Array(moviesByLocation.prefix(9))
                    let rest = Array(moviesByLocation.dropFirst(9))
                    let maxCount = max(top.map(\.count).max() ?? 1, 1)

                    Text("Eure Top-Orte")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)

                    VStack(spacing: 8) {
                        ForEach(Array(top.enumerated()), id: \.element.location) { index, entry in
                            Button {
                                presentDrilldown(.location(entry.location), context: context)
                            } label: {
                                // Re-use the same leaderboard design as Genres.
                                genreLeaderboardRow(
                                    rank: index + 1,
                                    genre: entry.location,
                                    count: entry.count,
                                    totalMovies: totalMovies,
                                    maxCount: maxCount
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("stats.location.\(entry.location)")
                        }
                    }
                    .transaction { $0.animation = nil }

                    if !rest.isEmpty {
                        DisclosureGroup("Mehr anzeigen (\(rest.count))") {
                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 120), spacing: 8)],
                                alignment: .leading,
                                spacing: 8
                            ) {
                                ForEach(rest.prefix(24), id: \.location) { entry in
                                    Button {
                                        presentDrilldown(.location(entry.location), context: context)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(entry.location)
                                                .font(.caption)

                                            Text("\(entry.count)")
                                                .font(.caption2)
                                                .foregroundStyle(statsTheme.metadata)
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(statsTheme.inset)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .transaction { $0.animation = nil }
                            .padding(.top, 6)
                        }
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                        .padding(.top, 2)
                    }

                    Text("Tippe einen Ort, um die passenden Filme im Zeitraum zu sehen.")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }
            }
        }
    }

    var suggestionsCard: some View {
        let context = movieStore.ratingWriteContext
        return StatsDashboardCard(title: "Vorgeschlagen von", systemImage: "person.fill.questionmark") {
            VStack(alignment: .leading, spacing: 10) {
                if suggestionsByUser.isEmpty {
                    Text("Keine Vorschläge im ausgewählten Zeitraum/Ort.")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)
                } else {
                    let totalMovies = max(filteredMovies.count, 1)
                    let top = Array(suggestionsByUser.prefix(9))
                    let rest = Array(suggestionsByUser.dropFirst(9))
                    let maxCount = max(top.map(\.count).max() ?? 1, 1)

                    Text("Eure Top-Empfehler")
                        .font(.subheadline)
                        .foregroundStyle(statsTheme.metadata)

                    VStack(spacing: 8) {
                        ForEach(Array(top.enumerated()), id: \.element.name) { index, entry in
                            Button {
                                presentDrilldown(.suggestedBy(entry.name), context: context)
                            } label: {
                                // Same leaderboard look as Genres.
                                genreLeaderboardRow(
                                    rank: index + 1,
                                    genre: entry.name,
                                    count: entry.count,
                                    totalMovies: totalMovies,
                                    maxCount: maxCount
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("stats.suggester.\(entry.name)")
                        }
                    }
                    .transaction { $0.animation = nil }

                    if !rest.isEmpty {
                        DisclosureGroup("Mehr anzeigen (\(rest.count))") {
                            LazyVGrid(
                                columns: [GridItem(.adaptive(minimum: 120), spacing: 8)],
                                alignment: .leading,
                                spacing: 8
                            ) {
                                ForEach(rest.prefix(24), id: \.name) { entry in
                                    Button {
                                        presentDrilldown(.suggestedBy(entry.name), context: context)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Text(entry.name)
                                                .font(.caption)

                                            Text("\(entry.count)")
                                                .font(.caption2)
                                                .foregroundStyle(statsTheme.metadata)
                                                .monospacedDigit()
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 7)
                                        .background(statsTheme.inset)
                                        .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .transaction { $0.animation = nil }
                            .padding(.top, 6)
                        }
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                        .padding(.top, 2)
                    }

                    Text("Tippe eine Person, um ihre vorgeschlagenen Filme zu sehen.")
                        .font(.caption)
                        .foregroundStyle(statsTheme.metadata)
                }
            }
        }
    }
}
