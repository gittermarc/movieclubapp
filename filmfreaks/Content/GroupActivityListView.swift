//
//  GroupActivityListView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 06.02.26.
//

internal import SwiftUI

struct GroupActivityListView: View {
    @Environment(\.clubActivityModel) private var sharedActivityModel
    @StateObject private var fallbackActivityModel = ContentActivityPreviewModel()

    var body: some View {
        GroupActivityListContent(activityModel: sharedActivityModel ?? fallbackActivityModel)
    }
}

private struct GroupActivityListContent: View {
    @ObservedObject var activityModel: ContentActivityPreviewModel

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors
    @Environment(\.movieNightRatingAction) private var ratingAction

    @State private var selectedMovieNight: MovieNightSheetSelection? = nil
    @State private var selectedMovieNightContext: MovieRatingWriteContext?
    @State private var pendingRating: MovieNightRatingRoute?
    @State private var personalPlanningOwnsDetail = false
    @State private var pendingPersonalPlanningHandoff: (token: UUID, coordinator: AppRatingHandoffCoordinator)?

    private var movieNightSelection: Binding<MovieNightSheetSelection?> {
        let context = movieStore.ratingWriteContext
        let selectedGroupId = groupId
        return Binding(
            get: { selectedMovieNight },
            set: { selection in
                guard movieStore.ratingWriteContext == context else { return }
                guard selection == nil || selection?.groupId == selectedGroupId else { return }
                selectedMovieNightContext = selection == nil ? nil : context
                selectedMovieNight = selection
            }
        )
    }

    private var groupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var personalContext: ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId, userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser, members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
    }

    private var unifiedEvents: [UnifiedGroupActivityEvent] {
        activityModel.snapshot(for: personalContext)?.allItems ?? []
    }

    var body: some View {
        Group {
            if activityModel.snapshot(for: personalContext) == nil {
                if colors.access.reduceMotion {
                    Label("Aktivitäten werden geladen", systemImage: "clock")
                } else {
                    ProgressView("Aktivitäten werden geladen")
                }
            } else if unifiedEvents.isEmpty {
                ContentUnavailableView(
                    "Keine Aktivität",
                    systemImage: "sparkles",
                    description: Text("Wenn in der Gruppe was passiert, siehst du es hier.")
                )
            } else {
                List {
                    ForEach(unifiedEvents) { event in
                        UnifiedGroupActivityRowView(event: event, movieNightSelection: movieNightSelection)
                            .padding(.vertical, colors.palette == nil ? 4 : displaySettings.metrics.compactRowVerticalPadding)
                            .listRowBackground(colors.palette.map { colors.cards ? $0.card : $0.canvas })
                            .listRowSeparatorTint(colors.palette?.separator)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(colors.palette == nil ? .automatic : .hidden)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(colors.text)
        .background((colors.palette?.canvas ?? .clear).ignoresSafeArea())
        .navigationTitle("Aktivität")
        .onAppear {
            activityModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                               userStore: userStore, displaySettings: displaySettings)
            markViewed()
        }
        .sheet(item: $selectedMovieNight, onDismiss: {
            let personalHandoff = pendingPersonalPlanningHandoff
            pendingPersonalPlanningHandoff = nil
            let route = pendingRating
            pendingRating = nil
            if let personalHandoff {
                personalHandoff.coordinator.didDismiss(id: personalHandoff.token)
                return
            }
            if let route { ratingAction(route) }
        }) { selection in
          if let context = selectedMovieNightContext,
             movieStore.ratingWriteContext == context || personalPlanningOwnsDetail {
            MovieNightDetailSheet(groupId: selection.groupId, eventId: selection.id, context: context,
                onRatingRequest: { route in
                    guard route.isCurrent, route.request.writeContext == context,
                          selectedMovieNight?.id == selection.id else { return }
                    pendingRating = route
                    selectedMovieNight = nil
                }, onPersonalCalendarOwnershipChange: { ownsPresentation in
                    personalPlanningOwnsDetail = ownsPresentation
                    if !ownsPresentation, movieStore.ratingWriteContext != context {
                        selectedMovieNight = nil
                    }
                }, onPersonalCalendarHandoff: { token, coordinator in
                    pendingPersonalPlanningHandoff = (token, coordinator)
                    selectedMovieNight = nil
                })
                .environmentObject(movieNightStore)
                .environmentObject(userStore)
                .environmentObject(displaySettings)
          }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            if !personalPlanningOwnsDetail {
                selectedMovieNight = nil
                selectedMovieNightContext = nil
            }
            pendingRating = nil
        }
        .onChange(of: userStore.selectedUser?.id) { _, _ in
            markViewed()
        }
        .onChange(of: personalContext.isAvailable) { _, available in
            // A feed opened during the group/member handoff becomes readable
            // only once the matching profile arrives. Never mark an orphaned
            // profile viewed, but keep the feed's read contract when it resolves.
            if available { markViewed() }
        }
    }

    private func markViewed() {
        let context = personalContext
        guard context.groupId == context.userGroupId,
              userStore.selectedUser == nil || context.isAvailable else { return }
        GroupActivitySessionStateStore.markViewed(
            groupId: groupId,
            userId: userStore.selectedUser?.id,
            userName: userStore.selectedUser?.name
        )
    }
}
