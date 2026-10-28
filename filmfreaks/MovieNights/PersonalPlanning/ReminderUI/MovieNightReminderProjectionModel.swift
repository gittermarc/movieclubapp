import Combine
import Foundation

nonisolated struct MovieNightReminderRow: Identifiable, Equatable, Sendable {
    var id: MovieNightReminderKey { choice.key }
    var key: MovieNightReminderKey { choice.key }
    let choice: MovieNightReminderChoice
    let status: MovieNightReminderStatus
    var title: String { choice.evidence?.message?.movieTitle ?? "Filmabend" }
    var fireDate: Date? {
        guard let term = choice.evidence?.term, let duration = choice.leadTime.duration else { return nil }
        return term.date.addingTimeInterval(-duration)
    }
}

/// A single observer per surface, never a settings/pending read per row.
@MainActor
final class MovieNightReminderProjectionModel: ObservableObject {
    @Published private(set) var rows: [MovieNightReminderRow] = []
    @Published private(set) var issue: String?
    @Published private(set) var hasLoaded = false
    private var groupID: String?
    private var memberID: UUID?
    private var services: MovieNightReminderServices?
    private var observations: [AnyCancellable] = []
    private var system = MovieNightReminderSystemState()
    private var permission: NotificationsPermissionState = .notRead
    private var latestSourceIssue: String?

    func isLoadedFor(groupID: String, memberID: UUID) -> Bool {
        hasLoaded && self.groupID == groupID && self.memberID == memberID
    }

    func isObserving(groupID: String, memberID: UUID) -> Bool {
        self.groupID == groupID && self.memberID == memberID
    }

    func observe(groupID: String?, memberID: UUID?, services: MovieNightReminderServices?) {
        if self.groupID == groupID, self.memberID == memberID,
           self.services?.preferences === services?.preferences,
           self.services?.reconciler === services?.reconciler { refresh(); return }
        observations.removeAll()
        hasLoaded = false
        self.groupID = groupID; self.memberID = memberID; self.services = services
        guard let services else { rows = []; issue = nil; return }
        system = services.reconciler.state; permission = services.permissions.state
        latestSourceIssue = services.sourceIssue()
        observations.append(services.preferences.$revision.dropFirst().sink { [weak self] _ in self?.refresh() })
        observations.append(services.reconciler.$state.dropFirst().sink { [weak self] value in
            self?.system = value; self?.refresh()
        })
        observations.append(services.permissions.$state.dropFirst().sink { [weak self] value in
            self?.permission = value; self?.refresh()
        })
        observations.append(services.sourceChanges.sink { [weak self] value in
            self?.latestSourceIssue = value; self?.refresh()
        })
        refresh()
    }

    func refresh() {
        rows = []; issue = nil; hasLoaded = false
        guard let services, let groupID, let memberID else { return }
        do {
            rows = try services.preferences.snapshot().filter {
                $0.key.groupID == groupID && $0.key.memberID == memberID
            }.map {
                MovieNightReminderRow(choice: $0, status: .project(choice: $0,
                    system: system, permission: permission))
            }.sorted {
                if $0.fireDate != $1.fireDate { return ($0.fireDate ?? .distantFuture) < ($1.fireDate ?? .distantFuture) }
                return $0.key.sortKey < $1.key.sortKey
            }
            hasLoaded = true
            issue = ([latestSourceIssue].compactMap { $0 } + system.issues).joined(separator: "\n")
            if issue?.isEmpty == true { issue = nil }
        } catch { issue = error.localizedDescription }
    }

    /// One explicit overview action, shared across its value-only rows.
    func retrySystem() async {
        guard let services, let groupID, let memberID else { return }
        _ = await services.permissions.refreshSettings()
        guard self.groupID == groupID, self.memberID == memberID,
              self.services?.preferences === services.preferences,
              self.services?.reconciler === services.reconciler else { return }
        services.requestReconcile()
    }
}
