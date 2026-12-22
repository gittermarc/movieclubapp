//
//  GroupSettingsView.swift
//  filmfreaks
//
//  Gruppenverwaltung: CloudKit-Sharing Gruppen.
//

internal import SwiftUI
import CloudKit

struct GroupSettingsView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var groupStore: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appContextTransition) private var contextTransition
    @Environment(\.appRefreshAction) private var appRefresh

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
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("groups.discovery.row.\(group.id)")
    }

    private func retryDiscovery() {
        guard !isRetryingDiscovery else { return }
        isRetryingDiscovery = true
        Task { @MainActor in
            defer { isRetryingDiscovery = false }
            _ = await appRefresh?(.groupsRetry, movieStore.ratingWriteContext)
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
            // These are three sections, not lazy rows. The middle section
            // already lays out all groups together. Keep the summary and the
            // creation field mounted as discovery changes the section heights.
            VStack(alignment: .leading, spacing: 24) {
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

                    if let feedback = groupStore.movieFeedback {
                        MovieFeedbackCleanupStatus(lifecycle: feedback) { id, phase in
                            let runtime = groupStore.discoveryTicket.runtimeID
                            let activation = movieStore.ratingWriteContext
                            performContextTransition {
                                Task { @MainActor in
                                    guard movieStore.ratingWriteContext == activation,
                                          groupStore.discoveryTicket.runtimeID == runtime,
                                          feedback.pending[id] == phase else { return }
                                    if phase == .prepared {
                                        _ = await feedback.resolveInterruptedRemoval(groupID: id)
                                    } else {
                                        _ = await feedback.authorizeCleanup(groupID: id)
                                    }
                                }
                            }
                        }
                        .disabled(isPerformingGroupAction)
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
        #if DEBUG
        // Apply the fixture's text size inside the presented group screen, too.
        .transformEnvironment(\.dynamicTypeSize) { [enabled = AppShellUITestConfiguration.usesAccessibleGroups] size in
            if enabled { size = .accessibility5 }
        }
        #endif
        .accessibilityIdentifier("groups.scroll")
        .background((theme.palette?.canvas ?? Color(.systemGroupedBackground)).ignoresSafeArea())
        .modifier(MovieDetailBar())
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
        .appShellUITestRefreshControls()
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
            movieStore.activateGroup(id: group.id, name: group.name, refresh: false)
            userStore.loadUsers(forGroupId: group.id, refresh: false)
            let activation = movieStore.ratingWriteContext

            Task {
                _ = await appRefresh?(.groupActivation, activation)
            }
        }
    }

    private func switchToLocalGroup() {
        performContextTransition {
            movieStore.activateGroup(id: nil, name: nil, refresh: false)
            userStore.loadUsers(forGroupId: nil, refresh: false)
            let activation = movieStore.ratingWriteContext

            Task {
                _ = await appRefresh?(.groupActivation, activation)
            }
        }
    }

    private func performContextTransition(onCancel: (@MainActor () -> Void)? = nil,
                                          _ operation: @escaping @MainActor () -> Void) {
        let activation = movieStore.ratingWriteContext
        let guardedOperation: @MainActor () -> Void = {
            guard movieStore.ratingWriteContext == activation else { onCancel?(); return }
            operation()
        }
        if let contextTransition { contextTransition(guardedOperation, onCancel: { onCancel?() }) }
        else { guardedOperation() }
    }

    private func refreshScreen(forceMovieNightRefresh: Bool) async {
        _ = await appRefresh?(forceMovieNightRefresh ? .pullToRefresh : .groupsVisible,
                          movieStore.ratingWriteContext)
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
        let accountRuntime = groupStore.discoveryTicket.runtimeID
        isPerformingGroupAction = true

        do {
            switch action.kind {
            case .deleteOwned:
                try await groupStore.deleteOwnedGroup(action.group)
            case .leaveShared:
                try await groupStore.leaveSharedGroup(action.group)
            }

            guard movieStore.ratingWriteContext == activation,
                  groupStore.discoveryTicket.runtimeID == accountRuntime,
                  !Task.isCancelled else {
                isPerformingGroupAction = false
                return
            }
            // Another window may have opened an editor during the CloudKit
            // mutation. Local removal and activation need a fresh real handoff.
            performContextTransition(onCancel: { isPerformingGroupAction = false }) {
                defer { isPerformingGroupAction = false }
                guard movieStore.ratingWriteContext == activation,
                      groupStore.discoveryTicket.runtimeID == accountRuntime else { return }
                movieStore.persistence.deleteGroupData(groupId: action.group.id)
                if let feedback = groupStore.movieFeedback {
                    // This handoff is the authorization, even if the view is
                    // dismissed while the process owner finishes the cleanup.
                    Task { _ = await feedback.authorizeCleanup(groupID: action.group.id) }
                }
                SelectedUserSelectionStore.setSelectedUser(groupId: action.group.id, userId: nil, userName: nil,
                                                           defaults: userStore.defaults)
                movieStore.knownGroups.removeAll { $0.id == action.group.id }

                if movieStore.currentGroupId == action.group.id {
                    movieStore.activateGroup(id: nil, name: nil, refresh: false)
                    userStore.loadUsers(forGroupId: nil, refresh: false)
                    let localActivation = movieStore.ratingWriteContext
                    Task { _ = await appRefresh?(.groupActivation, localActivation) }
                }
            }
        } catch {
            isPerformingGroupAction = false
            guard movieStore.ratingWriteContext == activation,
                  groupStore.discoveryTicket.runtimeID == accountRuntime,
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
