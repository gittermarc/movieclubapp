import Combine
import Foundation

/// All windows share this owner. Each asynchronous operation has one synchronous
/// MainActor transaction: fresh read, current admission, atomic write, read-back.
/// There is no await between checking rights and confirming the local commit.
@MainActor
final class MovieNightReminderPreferenceStore: ObservableObject {
    @Published private(set) var revision = UUID()
    static let shared: MovieNightReminderPreferenceStore = {
        guard DataSafetyRuntime.allowsLiveServices else {
            return MovieNightReminderPreferenceStore(persistence: MovieNightReminderMemoryPersistence())
        }
        return MovieNightReminderPreferenceStore(persistence: MovieNightReminderFilePersistence(
            rootURL: GroupScopedStorage.applicationSupportRootURL(),
            allowsAccess: { DataSafetyRuntime.allowsLiveServices }
        ))
    }()

    private let persistence: any MovieNightReminderPersistence
    /// Only explicit preference acceptance is an outer reconcile trigger.
    /// Planner checkpoints do not recursively trigger their own OS work.
    var preferenceDidChange: (@MainActor () -> Void)?

    init(persistence: any MovieNightReminderPersistence) {
        self.persistence = persistence
    }

    func snapshot() throws -> [MovieNightReminderChoice] {
        try read().choices.sorted { $0.key.sortKey < $1.key.sortKey }
    }

    func set(_ command: MovieNightReminderCommand, admission: any MovieNightReminderAdmission,
             source: MovieNightReminderSource, now: Date) async throws -> MovieNightReminderAcceptance {
        var snapshot = try read()
        if let previous = snapshot.operations.first(where: { $0.command.operationID == command.operationID }) {
            guard previous.command == command else { throw MovieNightReminderPersistenceError.operationConflict }
            // Read-only acknowledgement of this exact earlier durable operation.
            // It never reactivates its choice or supplies current UI rights.
            preferenceDidChange?()
            return previous
        }
        try validate(command, admission: admission, source: source, now: now)
        let existingIndex = snapshot.choices.firstIndex { $0.key == command.key }
        let existing = existingIndex.map { snapshot.choices[$0] }
        let unchanged = existing.map {
            $0.leadTime == command.leadTime && ($0.endReason == nil
                || (command.leadTime == .off && $0.endReason == .disabled))
        } ?? false
        let choice: MovieNightReminderChoice
        if unchanged, let existing {
            choice = existing
        } else {
            let oldGeneration = existing?.generation ?? 0
            guard oldGeneration < UInt64.max else { throw MovieNightReminderPersistenceError.generationExhausted }
            let memberName: String
            if case .available(let facts) = source { memberName = facts.memberName }
            else { memberName = existing?.memberName ?? "" }
            choice = MovieNightReminderChoice(key: command.key, choiceID: command.operationID,
                leadTime: command.leadTime, generation: oldGeneration + 1,
                memberName: memberName, changedAt: now,
                endReason: command.leadTime == .off ? .disabled : nil, evidence: nil)
        }
        if let existingIndex { snapshot.choices[existingIndex] = choice }
        else { snapshot.choices.append(choice) }
        let acceptance = MovieNightReminderAcceptance(command: command, choiceID: choice.choiceID,
            generation: choice.generation, acceptedAt: now)
        snapshot.operations.append(acceptance)
        try commit(snapshot)
        preferenceDidChange?()
        return acceptance
    }

    func reconcile(sources: [MovieNightReminderKey: MovieNightReminderSource], now: Date,
                   nonOwnedPendingCount: Int = 0) async throws -> MovieNightReminderPlan {
        try reconcileConfirmed(sources: sources, now: now, nonOwnedPendingCount: nonOwnedPendingCount)
    }

    /// Synchronous durable boundary for ordered terminal domain facts. A remove
    /// followed by an insertion in the same actor turn cannot lose its end fact.
    func reconcileConfirmed(sources: [MovieNightReminderKey: MovieNightReminderSource], now: Date,
                            nonOwnedPendingCount: Int = 0) throws -> MovieNightReminderPlan {
        var snapshot = try read()
        let plan = try MovieNightReminderPlanner(now: now).plan(choices: snapshot.choices,
            sources: sources, nonOwnedPendingCount: nonOwnedPendingCount)
        if snapshot.choices != plan.choices {
            snapshot.choices = plan.choices
            try commit(snapshot)
        }
        // Even an unchanged plan follows a successful fresh local read. A failed
        // write/read-back never returns requests for a later system action.
        return plan
    }

    private func validate(_ command: MovieNightReminderCommand,
                          admission: any MovieNightReminderAdmission,
                          source: MovieNightReminderSource, now: Date) throws {
        guard command.key.isValid, admission.key == command.key, admission.isCurrent,
              admission.source.event.groupId == command.key.groupID,
              admission.source.event.id == command.key.eventID,
              now.timeIntervalSinceReferenceDate.isFinite else {
            throw MovieNightReminderPersistenceError.invalidAdmission
        }
        guard command.leadTime != .off else { return }
        guard case .available(let facts) = source,
              admission.matches(facts),
              facts.event == admission.source.event,
              (try? facts.event.termIdentity()) == admission.source.term,
              facts.memberIDs.contains(command.key.memberID) else {
            throw MovieNightReminderPersistenceError.invalidAdmission
        }
        _ = try MovieNightCalendarEligibility.validate(eventID: command.key.eventID,
            groupID: command.key.groupID, events: [facts.event], responses: facts.responses,
            memberIDs: facts.memberIDs, now: now)
    }

    private func read() throws -> MovieNightReminderSnapshot {
        // No optimistic cache: a previous write may already be durable despite a
        // failed read-back. Every retry resolves that uncertainty from storage.
        try MovieNightReminderSnapshot.read(persistence.load())
    }

    private func commit(_ snapshot: MovieNightReminderSnapshot) throws {
        let data = try snapshot.encoded()
        try persistence.save(data)
        guard try persistence.load() == data else {
            throw MovieNightReminderPersistenceError.verificationFailed
        }
        revision = UUID()
    }
}
