#if DEBUG
internal import SwiftUI

/// Uses the production context, mode, count, filter, sort, view and sync header.
/// Only its destinations and data dependencies are isolated from cloud services.
@MainActor
struct RatingDraftUITestListHeader: View {
    @ObservedObject var fixture: RatingDraftUITestFixture
    let visibleCount: Int
    let isCurrent: Bool
    @Binding var viewStyle: MovieViewStyle
    var resultCountIsAvailable = true

    private var mode: Binding<MovieListMode> {
        Binding(get: { fixture.showsBacklog ? .backlog : .watched },
                set: { fixture.showsBacklog = $0 == .backlog })
    }

    private var sort: Binding<MovieSortOption> {
        Binding(get: { fixture.showsBacklog ? fixture.backlogSort : fixture.watchedSort },
                set: {
                    if fixture.showsBacklog { fixture.backlogSort = $0 }
                    else { fixture.watchedSort = $0 }
                })
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("Offline-Test").font(.caption).accessibilityIdentifier("rating.fixture.ready")
            ContentHeaderView(
                groupName: fixture.groupDisplayName,
                totalMoviesInGroup: fixture.movieStore.movies.count + fixture.movieStore.backlogMovies.count,
                activeListTotalCount: fixture.showsBacklog ? fixture.movieStore.backlogMovies.count : fixture.movieStore.movies.count,
                tintColor: .accentColor,
                activeMemberDisplayName: fixture.userStore.selectedUser?.name ?? "Mitglied auswählen",
                activeMemberInitials: fixture.userStore.selectedUser == nil ? "?" : "OT",
                hasActiveMemberSelected: fixture.userStore.selectedUser != nil,
                activeMember: fixture.userStore.selectedUser,
                activeMemberGroupId: fixture.movieStore.currentGroupId,
                showsActivityButton: true, activityNewEventsCount: 0,
                onTapGroup: { fixture.showsGroupPicker = true },
                onTapActiveMember: { fixture.showsMemberPicker = true },
                onTapActivity: { fixture.showsActivity = true },
                shouldShowOnboardingChecklist: false,
                onboardingChecklistExpanded: .constant(false),
                onboardingStepsCompletedCount: 4, isGroupStepComplete: true,
                isMembersStepComplete: true, isFirstMovieStepComplete: true,
                isFirstRatingStepComplete: true, hasAnyMoviesInCurrentGroup: true,
                onTapOnboardingGroups: { fixture.showsGroupPicker = true },
                onTapOnboardingMembers: { fixture.showsMemberPicker = true },
                onTapOnboardingSearch: {}, selectedMode: mode, onModeChanged: {},
                metrics: fixture.displaySettings.metrics, selectedSort: sort,
                filterByUser: Binding(get: { fixture.personFilter }, set: { fixture.filterByUser = $0 }),
                users: fixture.userStore.users,
                filterLabelText: fixture.personFilter?.name ?? "Alle Mitglieder", filterHintText: nil,
                viewStyleRaw: Binding(get: { viewStyle.rawValue }, set: { viewStyle = MovieViewStyle(rawValue: $0) ?? .cards }),
                selectedViewStyle: viewStyle, isConnected: false,
                isSyncing: fixture.movieStore.isSyncing,
                pendingChangesCount: fixture.movieStore.pendingCloudChangesCount,
                lastError: fixture.movieStore.lastCloudSyncError,
                personalRatingFilter: $fixture.personalFilter, activeSearchText: $fixture.searchText,
                activeListResultCount: resultCountIsAvailable ? visibleCount : nil,
                isResultCountCurrent: isCurrent
            )
        }
    }
}
#endif
