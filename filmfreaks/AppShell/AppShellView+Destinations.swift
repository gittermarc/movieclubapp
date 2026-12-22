internal import SwiftUI

extension AppShellView {
    @ViewBuilder
    func clubDestination(_ destination: AppClubDestination) -> some View {
        Group {
            if navigation.context == movieStore.ratingWriteContext {
                switch destination {
                // Planning owns its context inset so the section menu can
                // share that row. All other destinations use the plain inset.
                case .calendar: MovieNightPlanningView(initialSection: .calendar)
                case .roulette: MovieNightPlanningView(initialSection: .roulette)
                case .polls: MovieNightPlanningView(initialSection: .polls)
                case .activity:
                    let requestID = navigation.pendingActivityFeedback?.requestID
                    GroupActivityListView()
                        .appShellContextInset()
                        .task(id: requestID) {
                            guard let requestID, !Task.isCancelled else { return }
                            navigation.showActivityFeedback(requestID: requestID, current: movieStore.ratingWriteContext)
                        }
                case .pendingMovieNightResponses: ClubPendingResponsesView().appShellContextInset()
                case .ratingDrafts: ClubRatingDraftListView().appShellContextInset()
                case .movieNight(let selection):
                    if selection.isCurrent(in: movieStore.ratingWriteContext) {
                        MovieNightDetailSheet(groupId: selection.groupID ?? "", eventId: selection.eventID, isEmbedded: true,
                                              context: selection.context)
                            .appShellContextInset()
                    }
                }
            }
        }
        .toolbar { shellToolbar }
    }

    @ViewBuilder
    func statsDestination(_ destination: AppStatisticsDestination) -> some View {
        Group {
            if navigation.context == movieStore.ratingWriteContext {
                switch destination {
                case .timeline: TimelineView()
                case .goals: GoalsView()
                case .yearInReview(let id):
                    if let opening = navigation.yearInReviewOpening, opening.id == id,
                       opening.context == movieStore.ratingWriteContext {
                        YearInReviewDestination(opening: opening, clock: yearInReviewClock)
                            .environment(\.yearInReviewShareRoute, YearInReviewShareRoute(
                                navigation: navigation, opening: opening, handoff: ratingHandoff
                            ))
                            .id(ObjectIdentifier(opening))
                    }
                case .overview, .tasteDynamics: EmptyView()
                }
            }
        }
        .appShellContextInset(stylesNavigationBar: destination.usesShellNavigationBar)
        .toolbar { shellToolbar }
    }

    @ViewBuilder
    func presentedView(_ presentation: AppShellPresentation) -> some View {
        switch presentation {
        case .users: UsersView()
        case .groups:
            NavigationStack {
                GroupSettingsView()
                    .toolbar { ToolbarItem(placement: .confirmationAction) {
                        Button("Fertig") { navigation.presentation = nil }
                    } }
            }
        case .quickStart:
            QuickStartView(
                onOpenGroups: { finishQuickStart { openPresentation(.groups) } },
                onOpenUsers: { finishQuickStart { openPresentation(.users) } },
                onOpenSearch: { finishQuickStart { navigation.request(.discover(focusSearch: true)) } },
                onDone: { finishQuickStart() }
            )
        case .rating(let request):
            MovieRatingFlowHost(request: request, draftStore: draftStore,
                resumeAdmission: draftResumeAdmission(for: request),
                continuationAdmission: continuationAdmission(for: request))
        }
    }
}

private extension AppStatisticsDestination {
    var usesShellNavigationBar: Bool {
        // The story supplies a midnight bar and its own legible color scheme.
        if case .yearInReview = self { return false }
        return true
    }
}
