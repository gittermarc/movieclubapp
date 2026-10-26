internal import SwiftUI

/// Shared group/profile/activity row, independent of collection controls.
struct ClubContextHeaderView: View {
    @EnvironmentObject private var movieStore: MovieStore
    let onAction: (ClubContextAction) -> Void

    var body: some View {
        ClubContextHeaderContent(onAction: onAction)
            // Each activation owns its preview, including A → B → A. Detached
            // work from a removed row cannot populate the new row's model.
            .id(movieStore.ratingWriteContext.activationID)
    }
}

private struct ClubContextHeaderContent: View {
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @StateObject private var activityPreviewModel = ContentActivityPreviewModel()

    let onAction: (ClubContextAction) -> Void

    private var groupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var groupName: String {
        let name = movieStore.currentGroupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Lokale Sammlung" : name
    }

    private var activeMember: User? {
        let context = ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId,
            userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser,
            members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
        guard context.isAvailable, let id = userStore.selectedUser?.id else { return nil }
        return userStore.users.first { $0.id == id }
    }

    private var memberName: String {
        let name = activeMember?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Keins gewählt" : name
    }

    private var memberInitials: String {
        guard activeMember != nil else { return "–" }
        let parts = memberName.split(whereSeparator: { $0 == " " || $0 == "-" || $0 == "_" })
        guard let first = parts.first else { return "?" }
        if parts.count == 1 { return String(first.prefix(2)).uppercased() }
        return "\(first.prefix(1))\(parts.last!.prefix(1))".uppercased()
    }

    private var newEventsCount: Int {
        ContentActivityPreviewSnapshotBuilder.newEventsCount(
            in: activityPreviewModel.allItems,
            currentUserId: userStore.selectedUser?.id,
            currentUserName: userStore.selectedUser?.name,
            unseenThreshold: GroupActivitySessionStateStore.unseenThreshold(
                groupId: groupId,
                userId: userStore.selectedUser?.id,
                userName: userStore.selectedUser?.name
            )
        )
    }

    var body: some View {
        ContentContextBar(
            groupName: groupName,
            totalMoviesInGroup: movieStore.movies.count + movieStore.backlogMovies.count,
            tintColor: displaySettings.tintColor,
            activeMemberDisplayName: memberName,
            activeMemberInitials: memberInitials,
            hasActiveMemberSelected: activeMember != nil,
            activeMember: activeMember,
            activeMemberGroupId: movieStore.currentGroupId,
            showsActivityButton: displaySettings.showGroupActivityCard,
            activityNewEventsCount: newEventsCount,
            onTapGroup: { onAction(.groups) },
            onTapActiveMember: { onAction(.members) },
            onTapActivity: { onAction(.activity) }
        )
        .padding(.horizontal)
        .padding(.top, 4)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { updateActivityPreview() }
        .onChange(of: movieStore.movies) { _, _ in updateActivityPreview() }
        .onChange(of: movieStore.backlogMovies) { _, _ in updateActivityPreview() }
        .onChange(of: movieNightStore.activityByGroup) { _, _ in updateActivityPreview() }
        .onChange(of: displaySettings.ratingDisplayMode) { _, _ in updateActivityPreview() }
    }

    private func updateActivityPreview() {
        activityPreviewModel.update(
            movieStore: movieStore,
            movieNightStore: movieNightStore,
            currentGroupId: groupId,
            ratingDisplayMode: displaySettings.ratingDisplayMode
        )
    }
}
