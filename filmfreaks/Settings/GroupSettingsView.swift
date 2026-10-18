//
//  GroupSettingsView.swift
//  filmfreaks
//
//  Gruppenverwaltung: CloudKit-Sharing Gruppen.
//

internal import SwiftUI
import CloudKit

struct GroupSettingsView: View {
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var groupStore: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appContextTransition) private var contextTransition

    @State private var newCloudGroupName: String = ""
    @State private var migrateError: String?

    @State private var shareToPresent: CKShare?

    @State private var pendingGroupAction: GroupSettingsPendingAction?
    @State private var isPerformingGroupAction = false
    @State private var isRetryingDiscovery = false
    @StateObject private var activeCardModel = GroupSettingsActiveCardSnapshotModel()

    private var activeContext: GroupContext? {
        guard let gid = movieStore.currentGroupId, !gid.isEmpty else { return nil }
        return GroupContextStore.context(forGroupId: gid)
    }

    private var activeGroupBadgeText: String {
        if let id = movieStore.currentGroupId,
           let entry = groupStore.discovery.entry(for: id) {
            return GroupDiscoveryPresentation.badge(for: entry)
        }
        if movieStore.currentGroupId != nil { return "Noch nicht geprüft" }
        return GroupSettingsPresentation.activeGroupBadgeText(
            currentGroupId: movieStore.currentGroupId,
            activeContext: activeContext
        )
    }

    private var activeGroupDescription: String {
        if let id = movieStore.currentGroupId,
           let entry = groupStore.discovery.entry(for: id) {
            return GroupDiscoveryPresentation.detail(for: entry)
        }
        if movieStore.currentGroupId != nil {
            return "Der aktuelle Zugriff auf diese Cloud-Gruppe ist noch nicht bestätigt. Die gespeicherte Auswahl bleibt erhalten."
        }
        return GroupSettingsPresentation.activeGroupDescription(
            currentGroupId: movieStore.currentGroupId,
            activeContext: activeContext
        )
    }

    private func discoveryGroupCard(_ entry: GroupDiscoveryEntry) -> some View {
        let group = entry.context
        let shareAction: (() -> Void)? = group.isShared ? nil : { shareGroup(group) }
        return GroupSettingsGroupCardView(
            title: group.name,
            subtitle: GroupSettingsPresentation.groupKindText(for: group),
            detailText: GroupDiscoveryPresentation.detail(for: entry),
            badgeText: GroupDiscoveryPresentation.badge(for: entry),
            isActive: movieStore.currentGroupId == group.id,
            isPerformingGroupAction: isPerformingGroupAction,
            primaryActionTitle: "Wechseln",
            primaryActionSystemImage: "arrow.triangle.2.circlepath",
            onPrimaryAction: { switchToGroup(group) },
            onShareAction: shareAction,
            destructiveActionTitle: group.isShared ? "Gruppe verlassen" : "Gruppe löschen",
            destructiveActionSystemImage: group.isShared ? "rectangle.portrait.and.arrow.right" : "trash",
            onDestructiveAction: {
                if group.isShared { requestLeaveGroup(group) }
                else { requestDeleteGroup(group) }
            },
            areCloudActionsAvailable: groupStore.canUseCloudActions(for: group),
            accessibilityGroupID: group.id
        )
        .accessibilityIdentifier("groups.discovery.row.\(group.id)")
    }

    private func retryDiscovery() {
        guard !isRetryingDiscovery else { return }
        isRetryingDiscovery = true
        Task { @MainActor in
            defer { isRetryingDiscovery = false }
            await groupStore.refresh()
        }
    }

    private var activeGroupSummaryText: String {
        GroupSettingsPresentation.activeGroupSummary(
            memberCount: userStore.users.count,
            watchedCount: movieStore.movies.count,
            backlogCount: movieStore.backlogMovies.count
        )
    }

    private var normalizedCurrentGroupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canShareActiveGroup: Bool {
        guard let activeContext else { return false }
        return !activeContext.isShared && groupStore.canUseCloudActions(for: activeContext)
    }

    private var canSwitchToLocalGroup: Bool {
        movieStore.currentGroupId != nil
    }

    private var horizontalPadding: CGFloat {
        max(16, displaySettings.metrics.cardPadding + 6)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                GroupSettingsHeroCardView(
                    currentGroupName: movieStore.currentGroupName ?? "Standard",
                    activeGroupBadgeText: activeGroupBadgeText,
                    detailText: activeGroupDescription,
                    summaryText: activeGroupSummaryText,
                    snapshot: activeCardModel.snapshot,
                    canShareActiveGroup: canShareActiveGroup,
                    canSwitchToLocalGroup: canSwitchToLocalGroup,
                    isPerformingGroupAction: isPerformingGroupAction,
                    onShareActiveGroup: shareActiveGroup,
                    onSwitchToLocalGroup: switchToLocalGroup
                )

                VStack(alignment: .leading, spacing: 14) {
                    GroupSettingsSectionHeaderView(
                        title: "Gruppe wechseln",
                        subtitle: "Hier bestimmst du, in welchem Raum gerade Filme, Backlog und Mitglieder verwaltet werden."
                    )

                    GroupSettingsGroupCardView(
                        title: GroupSettingsPresentation.localGroupTitle(),
                        subtitle: "Lokale Standardgruppe",
                        detailText: GroupSettingsPresentation.localGroupDetailText(),
                        badgeText: "Lokal",
                        isActive: movieStore.currentGroupId == nil,
                        isPerformingGroupAction: isPerformingGroupAction,
                        primaryActionTitle: "Lokal nutzen",
                        primaryActionSystemImage: "iphone",
                        onPrimaryAction: switchToLocalGroup,
                        onShareAction: nil,
                        destructiveActionTitle: nil,
                        destructiveActionSystemImage: nil,
                        onDestructiveAction: nil
                    )

                    GroupSettingsCardContainer {
                        GroupDiscoveryStatusContentView(
                            presentation: GroupDiscoveryPresentation(result: groupStore.discovery),
                            accessibilityPrefix: "groups.discovery",
                            isRetrying: isRetryingDiscovery,
                            onRetry: retryDiscovery
                        )
                    }

                    if !groupStore.discovery.owned.entries.isEmpty {
                        GroupSettingsSectionHeaderView(title: "Eigene Gruppen", subtitle: nil)

                        ForEach(groupStore.discovery.owned.entries, id: \.context.id) { entry in
                            discoveryGroupCard(entry)
                        }
                    }

                    if !groupStore.discovery.shared.entries.isEmpty {
                        GroupSettingsSectionHeaderView(title: "Geteilte Gruppen", subtitle: nil)

                        ForEach(groupStore.discovery.shared.entries, id: \.context.id) { entry in
                            discoveryGroupCard(entry)
                        }
                    }

                    if groupStore.discovery.isConfirmedEmpty && groupStore.discovery.entries.isEmpty {
                        GroupSettingsEmptyStateCardView(
                            message: GroupSettingsPresentation.emptyCloudGroupsMessage()
                        )
                        .accessibilityIdentifier("groups.discovery.empty")
                    }
                }

                VStack(alignment: .leading, spacing: 14) {
                    GroupSettingsSectionHeaderView(
                        title: "Neue Gruppe erstellen",
                        subtitle: "Eine eigene Cloud-Gruppe ist ideal für Filmabende mit Freunden oder geteilte Backlogs."
                    )

                    GroupSettingsCreateGroupCardView(
                        newCloudGroupName: $newCloudGroupName,
                        isDisabled: isPerformingGroupAction,
                        onCreateGroup: createCloudGroup
                    )
                }
            }
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, 16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("Gruppen")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            updateActiveCardSnapshot()
            await refreshScreen(forceMovieNightRefresh: false)
            updateActiveCardSnapshot()
        }
        .refreshable {
            await refreshScreen(forceMovieNightRefresh: true)
            updateActiveCardSnapshot()
        }
        .onReceive(userStore.$users) { _ in
            updateActiveCardSnapshot()
        }
        .onReceive(movieStore.$movies) { _ in
            updateActiveCardSnapshot()
        }
        .onReceive(movieStore.$backlogMovies) { _ in
            updateActiveCardSnapshot()
        }
        .onReceive(movieStore.$currentGroupId) { _ in
            updateActiveCardSnapshot()
        }
        .onReceive(movieNightStore.$activityByGroup) { _ in
            updateActiveCardSnapshot()
        }
        .onReceive(displaySettings.$ratingDisplayMode) { _ in
            updateActiveCardSnapshot()
        }
        .sheet(
            isPresented: Binding(
                get: { shareToPresent != nil },
                set: { if !$0 { shareToPresent = nil } }
            )
        ) {
            if shareToPresent != nil {
                GroupShareSheetView(
                    container: CKContainer.default(),
                    share: Binding(
                        get: { shareToPresent! },
                        set: { shareToPresent = $0 }
                    )
                )
            } else {
                EmptyView()
            }
        }
        .confirmationDialog(
            pendingGroupAction?.title ?? "",
            isPresented: Binding(
                get: { pendingGroupAction != nil },
                set: { if !$0 { pendingGroupAction = nil } }
            )
        ) {
            if let action = pendingGroupAction {
                switch action.kind {
                case .deleteOwned:
                    Button("Gruppe löschen", role: .destructive) {
                        let pendingAction = action
                        pendingGroupAction = nil
                        performContextTransition { Task { await executeGroupAction(pendingAction) } }
                    }
                case .leaveShared:
                    Button("Gruppe verlassen", role: .destructive) {
                        let pendingAction = action
                        pendingGroupAction = nil
                        performContextTransition { Task { await executeGroupAction(pendingAction) } }
                    }
                }
            }

            Button("Abbrechen", role: .cancel) {
                pendingGroupAction = nil
            }
        } message: {
            Text(pendingGroupAction?.message ?? "")
        }
        .alert(
            "Aktion fehlgeschlagen",
            isPresented: Binding(
                get: { migrateError != nil },
                set: { if !$0 { migrateError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(migrateError ?? "")
        }
    }


    private func updateActiveCardSnapshot() {
        activeCardModel.update(
            input: GroupSettingsActiveCardSnapshotInput(
                users: userStore.users,
                movieEvents: movieStore.activityEvents(displayMode: displaySettings.ratingDisplayMode, limit: 24),
                movieNightEvents: movieNightStore.activityEvents(for: normalizedCurrentGroupId),
                movies: movieStore.movies,
                backlogMovies: movieStore.backlogMovies
            )
        )
    }

    private func createCloudGroup() {
        let activation = movieStore.ratingWriteContext
        let name = newCloudGroupName
        Task {
            do {
                let group = try await groupStore.createGroup(name: name)
                guard movieStore.ratingWriteContext == activation else { return }
                newCloudGroupName = ""
                switchToGroup(group)
            } catch {
                guard movieStore.ratingWriteContext == activation,
                      !isSupersededGroupAction(error) else { return }
                migrateError = error.localizedDescription
            }
        }
    }

    private func switchToGroup(_ group: GroupContext) {
        guard requireCurrentAccess(to: group) else { return }
        performContextTransition {
            guard requireCurrentAccess(to: group) else { return }
            movieStore.activateCloudGroup(group)
            userStore.loadUsers(forGroupId: group.id)
            let activation = movieStore.ratingWriteContext

            Task {
                await movieStore.refreshFromCloud(force: true)
                guard movieStore.ratingWriteContext == activation else { return }
                await movieNightStore.refreshFromCloud(groupId: group.id, force: true)
                guard movieStore.ratingWriteContext == activation else { return }
                await groupStore.refresh()
            }
        }
    }

    private func switchToLocalGroup() {
        performContextTransition {
            movieStore.activateLocalGroup()
            userStore.loadUsers(forGroupId: nil)
            let activation = movieStore.ratingWriteContext

            Task {
                await movieNightStore.refreshFromCloud(groupId: nil, force: true)
                guard movieStore.ratingWriteContext == activation else { return }
                await groupStore.refresh()
            }
        }
    }

    private func performContextTransition(_ operation: @escaping @MainActor () -> Void) {
        let activation = movieStore.ratingWriteContext
        let guardedOperation: @MainActor () -> Void = {
            guard movieStore.ratingWriteContext == activation else { return }
            operation()
        }
        if let contextTransition { contextTransition(guardedOperation) }
        else { guardedOperation() }
    }

    private func refreshScreen(forceMovieNightRefresh: Bool) async {
        let activation = movieStore.ratingWriteContext
        await groupStore.refresh()
        guard movieStore.ratingWriteContext == activation else { return }
        await movieNightStore.refreshFromCloud(groupId: activation.groupId, force: forceMovieNightRefresh)
    }

    private func shareActiveGroup() {
        guard let activeContext, !activeContext.isShared else { return }
        shareGroup(activeContext)
    }

    private func shareGroup(_ group: GroupContext) {
        guard requireCurrentAccess(to: group) else { return }
        let activation = movieStore.ratingWriteContext
        let ticket = groupStore.discoveryTicket
        Task {
            do {
                let share = try await groupStore.fetchOrCreateShare(for: group)
                guard movieStore.ratingWriteContext == activation,
                      groupStore.isCurrent(ticket),
                      groupStore.canUseCloudActions(for: group) else { return }
                shareToPresent = share
            } catch {
                guard movieStore.ratingWriteContext == activation,
                      groupStore.isCurrent(ticket) else { return }
                migrateError = error.localizedDescription
            }
        }
    }

    private func requestDeleteGroup(_ group: GroupContext) {
        guard requireCurrentAccess(to: group) else { return }
        pendingGroupAction = GroupSettingsPendingAction(kind: .deleteOwned, group: group)
    }

    private func requestLeaveGroup(_ group: GroupContext) {
        guard requireCurrentAccess(to: group) else { return }
        pendingGroupAction = GroupSettingsPendingAction(kind: .leaveShared, group: group)
    }

    private func executeGroupAction(_ action: GroupSettingsPendingAction) async {
        guard !isPerformingGroupAction, requireCurrentAccess(to: action.group) else { return }
        let activation = movieStore.ratingWriteContext
        isPerformingGroupAction = true
        defer { isPerformingGroupAction = false }

        do {
            switch action.kind {
            case .deleteOwned:
                try await groupStore.deleteOwnedGroup(action.group)
            case .leaveShared:
                try await groupStore.leaveSharedGroup(action.group)
            }

            guard movieStore.ratingWriteContext == activation else { return }
            PersistenceManager.shared.deleteGroupData(groupId: action.group.id)
            SelectedUserSelectionStore.setSelectedUser(groupId: action.group.id, userId: nil, userName: nil)
            movieStore.knownGroups.removeAll { $0.id == action.group.id }

            if movieStore.currentGroupId == action.group.id {
                movieStore.activateLocalGroup()
                userStore.loadUsers(forGroupId: nil)
            }
        } catch {
            guard movieStore.ratingWriteContext == activation,
                  !isSupersededGroupAction(error) else { return }
            migrateError = error.localizedDescription
        }
    }

    private func requireCurrentAccess(to group: GroupContext) -> Bool {
        guard groupStore.canUseCloudActions(for: group) else {
            migrateError = groupStore.discovery.entry(for: group.id)?.problem?.message
                ?? "Der aktuelle Zugriff auf diese Gruppe ist nicht bestätigt. Bitte prüfe die Gruppen erneut."
            return false
        }
        return true
    }

    private func isSupersededGroupAction(_ error: Error) -> Bool {
        error is CancellationError || (error as? GroupDiscoveryFailure)?.kind == .superseded
    }
}
