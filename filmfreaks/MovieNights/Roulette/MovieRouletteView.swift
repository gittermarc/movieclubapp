//
//  MovieRouletteView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI

struct MovieRouletteView: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.movieNightFilmPollLinkAction) private var filmPollLinkAction
    @Environment(\.appRatingHandoff) private var ratingHandoff
    @Environment(\.movieSelectionMetadata) private var metadata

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
        let activation = viewModel.activationRevision
        let pool = viewModel.poolRevision
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MovieRouletteHeaderCard(
                    viewModel: viewModel,
                    onManagePresets: { presentPresetManager(context: context, activation: activation) }
                )

                MovieSelectionFilterControls(session: viewModel.selectionFilter, movies: viewModel.filterMovies,
                    candidateRefs: viewModel.filterCandidateRefs)
                    .padding(displaySettings.metrics.cardPadding)
                    .movieNightCardSurface()

                if viewModel.excludedCandidateCount > 0 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(viewModel.excludedCandidateCount) Filme für diese Runde entfernt. Die Filter erhalten diesen Ausschluss.")
                            .font(.footnote).foregroundStyle(theme.metadata)
                            .fixedSize(horizontal: false, vertical: true)
                        Button("Entfernte Filme wieder einbeziehen") { viewModel.restoreExcludedCandidates() }
                            .frame(minHeight: 44)
                    }
                }

                MovieRouletteStageCard(viewModel: viewModel, onSpin: {
                    guard actionIsCurrent(context: context, activation: activation, pool: pool) else { return }
                    viewModel.spin()
                })

                MovieRouletteCandidatesCard(
                    viewModel: viewModel,
                    onManagePresets: { presentPresetManager(context: context, activation: activation) }
                )

                if let winningCandidate = viewModel.winningCandidate {
                    MovieRouletteResultCard(
                        candidate: winningCandidate,
                        sourceTitle: viewModel.resultSourceTitle,
                        message: viewModel.resultMessage,
                        onSuggestMovieNight: {
                            guard actionIsCurrent(context: context, activation: activation, pool: pool),
                                  viewModel.validateWinnerForAdoption(candidateID: winningCandidate.id,
                                    expectedPoolRevision: pool) else { return }
                            proposalContext = ProposalContext(
                                movieRef: winningCandidate.movieRef,
                                groupId: currentGroupId,
                                context: context,
                                activation: activation,
                                pool: pool
                            )
                        },
                        onSpinAgain: {
                            guard actionIsCurrent(context: context, activation: activation, pool: pool) else { return }
                            viewModel.spin()
                        },
                        onRemoveWinnerAndSpinAgain: removeWinnerAndSpinAgainAction(context: context, activation: activation, pool: pool)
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
        .movieNightPage(displaySettings)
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
            viewModel.selectionFilter.bindActivationSources(movies: movieStore, users: userStore, metadata: metadata)
            viewModel.bindActivationSources(movies: movieStore, users: userStore)
            syncFromStores()
        }
        .onDisappear { viewModel.selectionFilter.suspendMetadataWork() }
        .task(id: context) {
            guard movieStore.ratingWriteContext == context else { return }
            await movieNightStore.refreshFromCloud(groupId: context.groupId, force: false)
        }
        .onReceive(movieStore.$backlogMovies) { movies in
            syncFromStores(backlogMovies: movies)
        }
        .onReceive(movieNightStore.$presetsByGroup) { presets in
            syncFromStores(presets: presets[currentGroupId] ?? [])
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
        .onChange(of: viewModel.activationRevision) { _, _ in
            presetManagerContext = nil
            proposalContext = nil
            pendingFilmPollLink = nil
            syncFromStores()
        }
        .onChange(of: viewModel.poolRevision) { _, _ in
            if let proposalContext, proposalContext.pool != viewModel.poolRevision {
                self.proposalContext = nil
            }
        }
        .sheet(item: $proposalContext) { proposalContext in
          if actionIsCurrent(context: proposalContext.context, activation: proposalContext.activation, pool: proposalContext.pool) {
            ProposeMovieNightSheet(
                groupId: proposalContext.groupId,
                initialDate: defaultProposedStart,
                initialSuggestedMovie: proposalContext.movieRef,
                context: proposalContext.context,
                sourceAdmission: {
                    actionIsCurrent(context: proposalContext.context, activation: proposalContext.activation, pool: proposalContext.pool)
                },
                sourceCommitAdmission: {
                    actionIsCurrent(context: proposalContext.context, activation: proposalContext.activation, pool: proposalContext.pool)
                        && viewModel.validateWinnerForAdoption(candidateID: proposalContext.movieRef.movieId,
                            expectedPoolRevision: proposalContext.pool)
                }
            )
            .environmentObject(movieNightStore)
            .environmentObject(movieStore)
            .environmentObject(userStore)
            .environmentObject(displaySettings)
          }
        }
        .sheet(item: $presetManagerContext, onDismiss: presetManagerDidDismiss) { presentation in
          if movieStore.ratingWriteContext == presentation.context, viewModel.activationRevision == presentation.activation {
            MovieRoulettePresetManagementView(
                presets: currentGroupPresets,
                backlogMovies: currentGroupBacklogMovies,
                onCreatePreset: { name, movieRefs in
                    guard movieStore.ratingWriteContext == presentation.context,
                          viewModel.activationRevision == presentation.activation else { return }
                    _ = movieNightStore.saveRoulettePreset(groupId: presentation.groupId, name: name, movieRefs: movieRefs)
                    syncFromStores()
                },
                onUpdatePreset: { presetId, name, movieRefs in
                    guard movieStore.ratingWriteContext == presentation.context,
                          viewModel.activationRevision == presentation.activation else { return }
                    _ = movieNightStore.saveRoulettePreset(groupId: presentation.groupId, presetId: presetId, name: name, movieRefs: movieRefs)
                    viewModel.selectSource(.preset)
                    if let updatedPreset = movieNightStore.roulettePreset(for: presentation.groupId, presetId: presetId) {
                        viewModel.selectPreset(updatedPreset.id)
                    }
                    syncFromStores()
                },
                onDeletePreset: { presetId in
                    guard movieStore.ratingWriteContext == presentation.context,
                          viewModel.activationRevision == presentation.activation else { return }
                    movieNightStore.deleteRoulettePreset(groupId: presentation.groupId, presetId: presetId)
                    syncFromStores()
                }
            )
            .environmentObject(displaySettings)
            .environment(\.movieNightFilmPollLinkAction, MovieNightFilmPollLinkAction { route in
                let open: @MainActor @Sendable () -> Void = {
                    guard route.isCurrent, route.context == presentation.context,
                          viewModel.activationRevision == presentation.activation,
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

    private func removeWinnerAndSpinAgainAction(context: MovieRatingWriteContext, activation: UUID, pool: UUID) -> (() -> Void)? {
        guard viewModel.canRemoveWinnerAndSpinAgain else { return nil }
        return {
            guard actionIsCurrent(context: context, activation: activation, pool: pool) else { return }
            viewModel.removeWinningCandidateAndSpinAgain()
        }
    }

    private func presentPresetManager(context: MovieRatingWriteContext, activation: UUID) {
        guard movieStore.ratingWriteContext == context, modelContext == context,
              viewModel.activationRevision == activation else { return }
        presetManagerContext = PresetManagerContext(groupId: currentGroupId, context: context, activation: activation)
    }

    private func syncFromStores(backlogMovies: [Movie]? = nil, presets: [MovieRoulettePreset]? = nil) {
        modelContext = movieStore.ratingWriteContext
        viewModel.update(
            backlogMovies: backlogMovies ?? movieStore.backlogMovies,
            currentGroupId: movieStore.currentGroupId,
            currentGroupName: movieStore.currentGroupName,
            presets: presets ?? currentGroupPresets,
            filterContext: .init(context: movieStore.ratingWriteContext,
                memberID: userStore.selectedUser?.id, profileActivationID: userStore.groupActivationID)
        )
    }

    private func actionIsCurrent(context: MovieRatingWriteContext, activation: UUID, pool: UUID) -> Bool {
        movieStore.ratingWriteContext == context && modelContext == context
            && viewModel.activationRevision == activation && viewModel.poolRevision == pool
    }

    private struct ProposalContext: Identifiable {
        let movieRef: MovieNightMovieRef
        let groupId: String
        let context: MovieRatingWriteContext
        let activation: UUID
        let pool: UUID

        var id: UUID { movieRef.movieId }
    }

    private struct PresetManagerContext: Identifiable {
        let id = UUID()
        let groupId: String
        let context: MovieRatingWriteContext
        let activation: UUID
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
