internal import SwiftUI

/// Shared group/profile/activity row, independent of collection controls.
struct ClubContextHeaderView: View {
    @Environment(\.clubActivityModel) private var sharedActivityModel
    let onAction: (ClubContextAction) -> Void

    var body: some View {
        if let sharedActivityModel {
            ClubContextHeaderContent(activityPreviewModel: sharedActivityModel, onAction: onAction)
        } else {
            StandaloneClubContextHeader(onAction: onAction)
        }
    }
}

/// The shell supplies its existing projection, so only standalone callers
/// construct a fallback. Navigation hosts do not create unused extra models.
private struct StandaloneClubContextHeader: View {
    @StateObject private var activityModel = ContentActivityPreviewModel()
    let onAction: (ClubContextAction) -> Void

    var body: some View {
        ClubContextHeaderContent(activityPreviewModel: activityModel, onAction: onAction)
    }
}

private struct ClubContextHeaderContent: View {
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ObservedObject var activityPreviewModel: ContentActivityPreviewModel
    @State private var viewedRevision = 0

    let onAction: (ClubContextAction) -> Void

    private var groupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var groupName: String {
        let name = movieStore.currentGroupName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return name.isEmpty ? "Lokale Sammlung" : name
    }

    private var activeMember: User? {
        let context = personalContext
        guard context.isAvailable, let id = userStore.selectedUser?.id else { return nil }
        return userStore.users.first { $0.id == id }
    }

    private var personalContext: ContentPersonalRatingContext {
        ContentPersonalRatingContext(
            groupId: movieStore.currentGroupId,
            userGroupId: userStore.currentGroupId,
            selectedUser: userStore.selectedUser,
            members: userStore.users,
            writeContext: movieStore.ratingWriteContext
        )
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
        _ = viewedRevision
        return ContentActivityPreviewSnapshotBuilder.newEventsCount(
            in: activityPreviewModel.snapshot(for: personalContext)?.allItems ?? [],
            currentUserId: activeMember?.id,
            currentUserName: activeMember?.name,
            unseenThreshold: GroupActivitySessionStateStore.unseenThreshold(
                groupId: groupId,
                userId: activeMember?.id,
                userName: activeMember?.name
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
        .padding(.horizontal, 8)
        .padding(.top, 2)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            activityPreviewModel.bind(movieStore: movieStore, movieNightStore: movieNightStore,
                                      userStore: userStore, displaySettings: displaySettings)
        }
        .onReceive(NotificationCenter.default.publisher(for: .groupActivitySessionDidMarkViewed)) { _ in
            viewedRevision += 1
        }
    }

}
