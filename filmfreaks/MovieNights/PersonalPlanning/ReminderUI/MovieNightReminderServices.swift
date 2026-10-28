import Combine
import Foundation
internal import SwiftUI
internal import UIKit

/// References the existing process owners. Constructing services performs no IO.
@MainActor
struct MovieNightReminderServices {
    var preferences: MovieNightReminderPreferenceStore
    var reconciler: MovieNightReminderReconciler
    var permissions: NotificationsPermissionManager
    var source: @MainActor (MovieNightReminderKey) -> MovieNightReminderSource
    var requestReconcile: @MainActor () -> Void
    var now: @MainActor () -> Date
    var openSettings: @MainActor () -> Void = {}
    var sourceIssue: @MainActor () -> String? = { nil }
    var sourceChanges: AnyPublisher<String?, Never> = Empty().eraseToAnyPublisher()

    static func live(owner: MovieNightReminderProcessOwner,
                     permissions: NotificationsPermissionManager) -> Self {
        Self(preferences: owner.preferences, reconciler: owner.reconciler, permissions: permissions,
            source: { [weak owner] key in
                guard let owner, owner.allowsRuntime(), owner.accessIsConfirmed(key.groupID),
                      !owner.failedGroups.contains(key.groupID),
                      !owner.nights.isRefreshingFromCloud, !owner.users.isRefreshingFromCloud else {
                    return .unresolved(.temporary)
                }
                return owner.currentSource(key: key, memberName: "") ?? .unresolved(.notLoaded)
            }, requestReconcile: { [weak owner] in owner?.requestReconcile() }, now: owner.now,
            openSettings: {
                guard DataSafetyRuntime.allowsLiveServices,
                      let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            }, sourceIssue: { [weak owner] in owner?.sourceIssue },
            sourceChanges: owner.$sourceIssue.eraseToAnyPublisher())
    }
}

private nonisolated struct MovieNightReminderServicesKey: EnvironmentKey {
    static let defaultValue: MovieNightReminderServices? = nil
}

extension EnvironmentValues {
    var movieNightReminderServices: MovieNightReminderServices? {
        get { self[MovieNightReminderServicesKey.self] }
        set { self[MovieNightReminderServicesKey.self] = newValue }
    }
}
