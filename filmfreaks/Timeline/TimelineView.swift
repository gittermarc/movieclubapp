//
//  TimelineView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 21.12.25.
//

internal import SwiftUI

struct TimelineView: View {

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @StateObject var viewModel: TimelineViewModel
    private var reader = AppearancePaletteReader()
    @MovieDetailAccessibility private var accessibility

    init(viewModel: TimelineViewModel? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? TimelineViewModel())
    }

    private var palette: AppearancePalette? {
        reader.customPalette(for: displaySettings)?.shellSurface
    }

    // MARK: - Tuning (hier kannst du später easy nachjustieren)
    private let cardAspectRatio: CGFloat = 2.0 / 3.0      // 👈 Poster-Format (höher)
    private let parallaxStrength: CGFloat = 0.12           // subtil
    private let parallaxClamp: CGFloat = 26                // max +/- px

    var body: some View {
        let context = movieStore.ratingWriteContext
        let snapshot = viewModel.snapshot(for: context)

        ZStack {
            (palette?.canvas ?? Color(.systemGroupedBackground))
                .ignoresSafeArea()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14, pinnedViews: [.sectionHeaders]) {
                    TimelineHeaderView(
                        groupName: movieStore.currentGroupName,
                        filterMode: filterModeBinding,
                        selectedRange: selectedRangeBinding,
                        selectedYear: selectedYearBinding,
                        availableYears: snapshot?.availableYears ?? [viewModel.selectedYear],
                        movieCount: snapshot?.filteredMovies.count ?? 0
                    )
                    .padding(.horizontal)
                    .padding(.top)
                    .padding(.bottom, 6)

                    if let snapshot, snapshot.filteredMovies.isEmpty {
                        TimelineEmptyStateView()
                            .padding(.horizontal)
                            .padding(.top, 12)
                    } else if let snapshot {
                        ForEach(snapshot.monthGroups, id: \.monthStart) { group in
                            Section {
                                LazyVStack(alignment: .leading, spacing: 18) {
                                    ForEach(group.movies) { movie in
                                        TimelineRowView(
                                            movie: movie,
                                            destination: TimelineMovieDestination(movieID: movie.id, context: context),
                                            cardAspectRatio: cardAspectRatio,
                                            parallaxStrength: parallaxStrength,
                                            parallaxClamp: parallaxClamp
                                        )
                                        .padding(.horizontal)
                                    }
                                }
                                .padding(.top, 10)
                                .padding(.bottom, 2)
                            } header: {
                                monthHeader(date: group.monthStart)
                            }
                        }
                    } else {
                        ProgressView("Timeline wird aktualisiert")
                            .foregroundStyle(palette?.text ?? .primary)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }

                    Spacer(minLength: 16)
                }
            }
            .coordinateSpace(name: TimelinePosterCardView.coordinateSpaceName)
        }
        .navigationTitle("Timeline")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(MovieDetailBar())
        .modifier(MovieDetailAppearance())
        .navigationDestination(for: TimelineMovieDestination.self) { destination in
            TimelineMovieDetailDestinationView(destination: destination)
                .appShellContextInset()
        }
        .onAppear {
            refreshTimelineSnapshot()
        }
        .onChange(of: movieStore.movies) { _, _ in
            refreshTimelineSnapshot()
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            refreshTimelineSnapshot()
        }
    }

    // MARK: - Sticky Month Header

    private func monthHeader(date: Date) -> some View {
        let colors = palette
        return Text(monthFormatter.string(from: date))
            .font(.title3.bold())
            .foregroundStyle(colors?.text ?? .primary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .background {
                if let colors {
                    colors.header
                } else {
                    Color(.systemGroupedBackground)
                        .overlay {
                            if !accessibility.reduceTransparency && !accessibility.increasedContrast {
                                Rectangle().fill(.ultraThinMaterial.opacity(0.9))
                            }
                        }
                }
            }
            .overlay(alignment: .bottom) {
                if let colors {
                    Rectangle().fill(colors.separator).frame(height: 1)
                        .allowsHitTesting(false).accessibilityHidden(true)
                } else {
                    Divider().opacity(0.35)
                }
            }
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    TimelineView()
        .environmentObject(MovieStore.preview())
        .environmentObject(UserStore.preview())
        .environmentObject(DisplaySettings())
}
