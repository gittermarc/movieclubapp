//
//  MovieRouletteView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

struct MovieRouletteView: View {

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.movieNightFilmPollLinkAction) private var filmPollLinkAction
    @Environment(\.appRatingHandoff) private var ratingHandoff

    @StateObject private var viewModel = MovieRouletteViewModel()
    @State private var presetManagerContext: PresetManagerContext?
    @MovieDetailAccessibility private var accessibility
    @State private var modelContext: MovieRatingWriteContext?
    @State private var proposalContext: ProposalContext?
    @State private var pendingFilmPollLink: MovieNightFilmPollLinkRoute?

    private var currentGroupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var currentGroupPresets: [MovieRoulettePreset] {
        movieNightStore.roulettePresets(for: currentGroupId)
    }

    private var currentGroupBacklogMovies: [Movie] {
        MovieRouletteBacklogIndex(
            backlogMovies: movieStore.backlogMovies,
            activeGroupId: currentGroupId
        ).presetManagementMovies
    }

    var body: some View {
        let context = movieStore.ratingWriteContext
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MovieRouletteHeaderCard(
                    viewModel: viewModel,
                    onManagePresets: { presentPresetManager(context: context) }
                )

                MovieRouletteStageCard(viewModel: viewModel, onSpin: {
                    guard movieStore.ratingWriteContext == context, modelContext == context else { return }
                    viewModel.spin()
                })

                MovieRouletteCandidatesCard(
                    viewModel: viewModel,
                    onManagePresets: { presentPresetManager(context: context) }
                )

                if let winningCandidate = viewModel.winningCandidate {
                    MovieRouletteResultCard(
                        candidate: winningCandidate,
                        sourceTitle: viewModel.resultSourceTitle,
                        message: viewModel.resultMessage,
                        onSuggestMovieNight: {
                            guard movieStore.ratingWriteContext == context, modelContext == context else { return }
                            proposalContext = ProposalContext(
                                movieRef: winningCandidate.movieRef,
                                groupId: currentGroupId,
                                context: context
                            )
                        },
                        onSpinAgain: {
                            guard movieStore.ratingWriteContext == context, modelContext == context else { return }
                            viewModel.spin()
                        },
                        onRemoveWinnerAndSpinAgain: removeWinnerAndSpinAgainAction(context: context)
                    )
                    .transition(accessibility.reduceMotion ? .identity
                        : .asymmetric(insertion: .scale(scale: 0.96).combined(with: .opacity), removal: .opacity))
                }
            }
            .redacted(reason: modelContext == context ? [] : .placeholder)
            .disabled(modelContext != context)
            .accessibilityHidden(modelContext != context)
            .appSectionReadableWidth()
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .background(Color(.systemGroupedBackground))
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityIdentifier("movieNight.roulette.scroll")
        .animation(accessibility.reduceMotion ? nil : .spring(response: 0.46, dampingFraction: 0.86),
            value: viewModel.winningCandidate?.id)
        .transaction { transaction in
            if accessibility.reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.winningCandidate?.id)
        .onAppear {
            syncFromStores()
        }
        .task(id: context) {
            guard movieStore.ratingWriteContext == context else { return }
            await movieNightStore.refreshFromCloud(groupId: context.groupId, force: false)
        }
        .onReceive(movieStore.$backlogMovies) { _ in
            syncFromStores()
        }
        .onReceive(movieNightStore.$presetsByGroup) { _ in
            syncFromStores()
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            presetManagerContext = nil
            proposalContext = nil
            pendingFilmPollLink = nil
            viewModel.resetForGroupActivation()
            syncFromStores()
        }
        .onChange(of: movieStore.currentGroupName) { _, _ in
            syncFromStores()
        }
        .sheet(item: $proposalContext) { proposalContext in
          if movieStore.ratingWriteContext == proposalContext.context {
            ProposeMovieNightSheet(
                groupId: proposalContext.groupId,
                initialDate: defaultProposedStart,
                initialSuggestedMovie: proposalContext.movieRef,
                context: proposalContext.context
            )
            .environmentObject(movieNightStore)
            .environmentObject(movieStore)
            .environmentObject(userStore)
            .environmentObject(displaySettings)
          }
        }
        .sheet(item: $presetManagerContext, onDismiss: presetManagerDidDismiss) { presentation in
          if movieStore.ratingWriteContext == presentation.context {
            MovieRoulettePresetManagementView(
                presets: currentGroupPresets,
                backlogMovies: currentGroupBacklogMovies,
                onCreatePreset: { name, movieRefs in
                    guard movieStore.ratingWriteContext == presentation.context else { return }
                    _ = movieNightStore.saveRoulettePreset(groupId: presentation.groupId, name: name, movieRefs: movieRefs)
                    syncFromStores()
                },
                onUpdatePreset: { presetId, name, movieRefs in
                    guard movieStore.ratingWriteContext == presentation.context else { return }
                    _ = movieNightStore.saveRoulettePreset(groupId: presentation.groupId, presetId: presetId, name: name, movieRefs: movieRefs)
                    viewModel.selectSource(.preset)
                    if let updatedPreset = movieNightStore.roulettePreset(for: presentation.groupId, presetId: presetId) {
                        viewModel.selectPreset(updatedPreset.id)
                    }
                    syncFromStores()
                },
                onDeletePreset: { presetId in
                    guard movieStore.ratingWriteContext == presentation.context else { return }
                    movieNightStore.deleteRoulettePreset(groupId: presentation.groupId, presetId: presetId)
                    syncFromStores()
                }
            )
            .environmentObject(displaySettings)
            .environment(\.movieNightFilmPollLinkAction, MovieNightFilmPollLinkAction { route in
                let open = {
                    guard route.isCurrent, route.context == presentation.context,
                          presetManagerContext?.id == presentation.id else { return }
                    pendingFilmPollLink = route
                    presetManagerContext = nil
                }
                if let ratingHandoff { ratingHandoff.request(open, admission: { route.isCurrent }) }
                else { open() }
            })
          }
        }
    }

    private var defaultProposedStart: Date {
        Calendar.current.defaultMovieNightStart(for: .now)
    }

    private func presetManagerDidDismiss() {
        let route = pendingFilmPollLink
        pendingFilmPollLink = nil
        if let route { filmPollLinkAction(route) }
    }

    private func removeWinnerAndSpinAgainAction(context: MovieRatingWriteContext) -> (() -> Void)? {
        guard viewModel.canRemoveWinnerAndSpinAgain else { return nil }
        return {
            guard movieStore.ratingWriteContext == context, modelContext == context else { return }
            viewModel.removeWinningCandidateAndSpinAgain()
        }
    }

    private func presentPresetManager(context: MovieRatingWriteContext) {
        guard movieStore.ratingWriteContext == context, modelContext == context else { return }
        presetManagerContext = PresetManagerContext(groupId: currentGroupId, context: context)
    }

    private func syncFromStores() {
        modelContext = movieStore.ratingWriteContext
        viewModel.update(
            backlogMovies: movieStore.backlogMovies,
            currentGroupId: movieStore.currentGroupId,
            currentGroupName: movieStore.currentGroupName,
            presets: currentGroupPresets
        )
    }

    private struct ProposalContext: Identifiable {
        let movieRef: MovieNightMovieRef
        let groupId: String
        let context: MovieRatingWriteContext

        var id: UUID { movieRef.movieId }
    }

    private struct PresetManagerContext: Identifiable {
        let id = UUID()
        let groupId: String
        let context: MovieRatingWriteContext
    }
}

#Preview {
    let movieStore = MovieStore.preview()
    movieStore.currentGroupId = "group-preview"
    movieStore.currentGroupName = "Friday Crew"
    movieStore.backlogMovies = [
        Movie(title: "The Big Lebowski", year: "1998", posterPath: nil, addedAt: .now, addedByName: "Marc"),
        Movie(title: "Arrival", year: "2016", posterPath: nil, addedAt: .now.addingTimeInterval(-3600), addedByName: "Marc"),
        Movie(title: "Heat", year: "1995", posterPath: nil, addedAt: .now.addingTimeInterval(-7200), addedByName: "Marc")
    ].map { movie in
        var copy = movie
        copy.groupId = "group-preview"
        copy.groupName = "Friday Crew"
        return copy
    }

    let movieNightStore = MovieNightStore.preview()
    movieNightStore.presetsByGroup["group-preview"] = [
        MovieRoulettePreset(
            groupId: "group-preview",
            name: "Sonntagsfilme",
            sortIndex: 0,
            movieRefs: movieStore.backlogMovies.prefix(2).map { MovieNightMovieRef(movie: $0) }
        )
    ]

    return NavigationStack {
        MovieRouletteView()
            .navigationTitle("Filmroulette")
            .navigationBarTitleDisplayMode(.inline)
    }
    .environmentObject(movieStore)
    .environmentObject(movieNightStore)
    .environmentObject(UserStore.preview())
    .environmentObject(CloudKitGroupStore())
    .environmentObject(DisplaySettings())
}

private extension Calendar {
    func defaultMovieNightStart(for day: Date) -> Date {
        let base = startOfDay(for: day)
        if let candidate = date(bySettingHour: 20, minute: 0, second: 0, of: base) {
            return candidate
        }
        return day
    }
}
