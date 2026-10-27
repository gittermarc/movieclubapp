//
//  GoalsView.swift
//  filmfreaks
//
//  Jahresziel + Custom Goals (Decade / Actor / Director / Genre / Keyword)
//  Step 3+4: Goal Types als enum + generische Persistenz (1 Payload, 1 UI-Renderer)
//

internal import SwiftUI

// MARK: - GoalsView

@MainActor
struct GoalsView: View {

    @EnvironmentObject var movieStore: MovieStore
    @EnvironmentObject var goalsStore: GoalsStore

    @State var selectedYear: Int = Calendar.current.component(.year, from: Date())

    // ✅ Custom Goals (v3+)
    @State var goalBeingEdited: GoalsPresentation? = nil
    @State var selectedGoalForDetail: GoalsPresentation? = nil

    // TMDb Genres (für Genre-Goals)
    @State var tmdbGenres: [TMDbGenre] = []
    @State var isLoadingGenres = false

    // Matching-Metadaten-Enrichment (optional, nur wenn Goals es brauchen)
    @State var enrichmentContext: MovieRatingWriteContext?

    // MARK: - Body

    var body: some View {
        let context = movieStore.ratingWriteContext
        Group {
          if goalsStore.isCurrent(movieStore.ratingWriteContext) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    GoalsYearlyGoalCardView(
                        selectedYear: $selectedYear,
                        yearOptions: yearOptions(),
                        moviesInSelectedYear: moviesInSelectedYear,
                        yearlyTarget: yearlyTarget,
                        onSetYearlyTarget: { [context, year = selectedYear] target in
                            goalsStore.setYearlyTarget(target, selectedYear: year, context: context)
                        },
                        yearlyProgress: yearlyProgress
                    )

                    GoalsCustomGoalsSectionView(
                        visibleGoals: sortedCustomGoals(),
                        allGoalsCount: goalsStore.customGoals.count,
                        selectedYear: selectedYear,
                        matchesProvider: { goal in
                            matchingMovies(for: goal)
                        },
                        onEdit: { goal in
                            editGoal(goal, context: context)
                        },
                        onDelete: { goal in
                            goalsStore.deleteCustomGoal(goal, context: context)
                        },
                        onShowDetail: { goal in
                            guard goalsStore.isCurrent(context) else { return }
                            selectedGoalForDetail = GoalsPresentation(goal: goal, context: context)
                        }
                    )

                    Spacer(minLength: 12)
                }
                .padding()
            }
            .navigationTitle("Ziele")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            editGoal(ViewingCustomGoal(
                                type: .decade,
                                rule: .releaseDecade(availableDecades.last ?? 2000),
                                target: 10,
                                startYear: selectedYear,
                                durationYears: 1
                            ), context: context)
                        } label: {
                            Label("Decade-Ziel", systemImage: ViewingCustomGoalType.decade.systemImage)
                        }

                        Button {
                            editGoal(ViewingCustomGoal(
                                type: .person,
                                rule: .person(id: 0, name: "", profilePath: nil),
                                target: 10
                            ), context: context)
                        } label: {
                            Label("Darsteller-Ziel", systemImage: ViewingCustomGoalType.person.systemImage)
                        }

                        Button {
                            editGoal(ViewingCustomGoal(
                                type: .director,
                                rule: .director(id: 0, name: "", profilePath: nil),
                                target: 10
                            ), context: context)
                        } label: {
                            Label("Regie-Ziel", systemImage: ViewingCustomGoalType.director.systemImage)
                        }

                        Button {
                            editGoal(ViewingCustomGoal(
                                type: .genre,
                                rule: .genre(id: tmdbGenres.first?.id ?? 0, name: tmdbGenres.first?.name ?? ""),
                                target: 10
                            ), context: context)
                        } label: {
                            Label("Genre-Ziel", systemImage: ViewingCustomGoalType.genre.systemImage)
                        }

                        Button {
                            editGoal(ViewingCustomGoal(
                                type: .keyword,
                                rule: .keyword(id: 0, name: ""),
                                target: 10
                            ), context: context)
                        } label: {
                            Label("Keyword-Ziel", systemImage: ViewingCustomGoalType.keyword.systemImage)
                        }

                    } label: {
                        Image(systemName: "plus.circle.fill")
                    }
                    .accessibilityLabel("Neues Ziel")
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if isSyncingGoals {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Ziele werden synchronisiert …")
                            .font(.caption)
                    }
                    .padding(10)
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(radius: 4)
                    .padding()
                }
            }
            .sheet(item: $goalBeingEdited) { presentation in
              if movieStore.ratingWriteContext == presentation.context, goalsStore.isCurrent(presentation.context) {
                CustomGoalEditorView(
                    initialGoal: presentation.goal,
                    contextYear: selectedYear,
                    availableYears: Array(Set(yearOptions() + [presentation.goal.startYear])).sorted(by: >),
                    availableDecades: availableDecades,
                    actorSuggestions: actorSuggestions,
                    directorSuggestions: directorSuggestions,
                    availableGenres: computedGenresForEditor(),
                    onCancel: {
                        guard goalBeingEdited?.id == presentation.id else { return }
                        goalBeingEdited = nil
                    },
                    onSave: { updated in
                        guard goalBeingEdited?.id == presentation.id,
                              movieStore.ratingWriteContext == presentation.context,
                              goalsStore.isCurrent(presentation.context) else { return }
                        goalsStore.upsertCustomGoal(updated, context: presentation.context)
                        goalBeingEdited = nil
                        Task { await triggerMetadataEnrichmentIfNeeded() }
                    }
                )
              } else {
                ContentUnavailableView("Ziel nicht mehr verfügbar", systemImage: "target")
              }
            }
            .sheet(item: $selectedGoalForDetail) { presentation in
              if movieStore.ratingWriteContext == presentation.context, goalsStore.isCurrent(presentation.context) {
                GoalDetailView(
                    goal: presentation.goal,
                    movies: matchingMovies(for: presentation.goal),
                    selectedYear: selectedYear
                )
              } else {
                ContentUnavailableView("Ziel nicht mehr verfügbar", systemImage: "target")
              }
            }
          } else {
            ProgressView("Ziele werden geladen …")
          }
        }
        .task(id: movieStore.ratingWriteContext.activationID) {
            let context = movieStore.ratingWriteContext
            goalsStore.activate(context: context)
            await syncFromCloud(context: context)
            guard movieStore.ratingWriteContext == context else { return }
            await loadGenresIfNeeded()
            await triggerMetadataEnrichmentIfNeeded()
        }
        .onChange(of: selectedYear) { _, _ in
            Task { await triggerMetadataEnrichmentIfNeeded() }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            goalBeingEdited = nil
            selectedGoalForDetail = nil
            enrichmentContext = nil
        }
    }
}

// MARK: - Preview

#Preview {
    GoalsSheetView()
        .environmentObject(MovieStore.preview())
        .environmentObject(GoalsStore.preview())
        .environmentObject(DisplaySettings())
}
