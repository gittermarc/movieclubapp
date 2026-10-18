import Foundation

extension GoalsStore {
    func hasPendingYearlyWrites(groupId: String?) -> Bool {
        let prefix = "\(yearlyGoalsStorageKey(for: groupId))."
        return writeTails.keys.contains { $0.hasPrefix(prefix) }
    }

    func hasPendingCustomWrites(groupId: String?) -> Bool {
        writeTails[customGoalsStorageKey(for: groupId)] != nil
    }

    /// A small in-process ordering tail per existing cloud record. No retry journal or new payload.
    /// Group B stays independent while an accepted write from A is still finishing.
    func enqueueWrite(key: String, operation: @escaping @MainActor () async -> Void) {
        let previous = writeTails[key]?.task
        let id = UUID()
        let task = Task { [weak self] in
            await previous?.value
            await operation()
            if self?.writeTails[key]?.id == id { self?.writeTails[key] = nil }
        }
        writeTails[key] = (id, task)
    }
}
