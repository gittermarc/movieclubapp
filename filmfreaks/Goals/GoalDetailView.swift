//
//  GoalDetailView.swift
//  filmfreaks
//

internal import SwiftUI

// MARK: - Goal Detail View

struct GoalDetailView: View {
    let goal: ViewingCustomGoal
    let movies: [Movie]
    let selectedYear: Int

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @MovieDetailTheme private var theme
    @Environment(\.dynamicTypeSize) private var size

    private var row: AnyLayout {
        size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(spacing: 12))
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row {
                        Text(goal.title).font(.headline)
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                        if !size.isAccessibilitySize { Spacer(minLength: 0) }
                        Text("\(movies.count) / \(goal.target)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .listRowBackground(theme.listRow)
                .listRowSeparatorTint(theme.palette?.separator)

                if movies.isEmpty {
                    Text(verbatim: "Keine passenden Filme in \(selectedYear).")
                        .foregroundStyle(theme.metadata)
                        .listRowBackground(theme.listRow)
                } else {
                    ForEach(movies) { m in
                        if let idx = movieStore.movies.firstIndex(where: { $0.id == m.id }) {
                            NavigationLink {
                                MovieDetailView(
                                    movie: $movieStore.movies[idx],
                                    isBacklog: false
                                )
                            } label: {
                                goalDetailMovieRow(m)
                            }
                        } else {
                            goalDetailMovieRow(m)
                        }
                    }
                    .listRowBackground(theme.listRow)
                    .listRowSeparatorTint(theme.palette?.separator)
                }
            }
            .modifier(MovieDetailForm())
            .navigationTitle("Passende Filme")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @ViewBuilder
    private func goalDetailMovieRow(_ m: Movie) -> some View {
        row {
            GoalPosterTileView(movie: m, size: .init(width: 40, height: 60), cornerRadius: 8,
                               palette: theme.palette)

            VStack(alignment: .leading, spacing: 4) {
                Text(m.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)

                row {
                    Text(m.year)
                        .font(.caption)
                        .foregroundStyle(theme.metadata)

                    if let date = m.watchedDateText {
                        Text(verbatim: "• \(date)")
                            .font(.caption)
                            .foregroundStyle(theme.metadata)
                    }
                }
            }

            if !size.isAccessibilitySize { Spacer(minLength: 0) }

            if displaySettings.showRatings {
                let avg = displaySettings.showTMDbRatingsInLists
                ? m.displayAverage(for: displaySettings.ratingDisplayMode)
                : m.groupAverage(for: displaySettings.ratingDisplayMode)

                if let avg {
                    Text(String(format: "%.1f", avg))
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .foregroundStyle(theme.text)
                        .background(theme.palette?.inset ?? displaySettings.tintColor.opacity(0.12), in: Capsule())
                }
            }
        }
    }
}
