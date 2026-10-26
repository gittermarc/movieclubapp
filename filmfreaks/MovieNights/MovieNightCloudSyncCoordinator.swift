//
//  MovieNightCloudSyncCoordinator.swift
//  filmfreaks
//
//  Debounced + batched CloudKit sync for Movie Nights.
//

import Foundation

/// Debounced + batched CloudKit writer for movie night changes.
///
/// Mirrors the approach used for Movies (`MovieCloudSyncCoordinator`) but
/// supports multiple record types (events, responses, activity, presets).
@MainActor
final class MovieNightCloudSyncCoordinator {

    struct PendingEventSave {
        var groupId: String
        var event: MovieNightEvent
        var token: UUID
        var planningRecords: [MovieNightPlanningRecord] = []
        var planningCreation: MovieNightEvent? = nil
        var finalizationPlan: MovieNightPollFinalizationPlan? = nil
    }

    struct PendingActivitySave {
        var groupId: String
        var activity: MovieNightActivityEvent
        var token: UUID
    }

    struct PendingResponseSave {
        var groupId: String
        var response: MovieNightResponse
        var token: UUID
        var planningRecords: [MovieNightPlanningRecord] = []
    }

    struct PendingPresetSave {
        var groupId: String
        var preset: MovieRoulettePreset
        var token: UUID
    }

    struct PendingDelete {
        var groupId: String
        var token: UUID
    }

    struct PendingResponseDelete {
        var groupId: String
        var eventId: UUID
        var userId: UUID
        var token: UUID
    }

    private static let maxCloudKitModificationsPerOperation = MovieNightCloudKitModificationBatcher.defaultMaxItemsPerBatch

    let cloudStore: any MovieNightCloudWriting
    private let beginSync: () -> Void
    private let endSync: () -> Void
    private let networkIsAvailable: () -> Bool
    private let pendingCountDidChange: (_ count: Int, _ groupId: String) -> Void
    private let batchDidSucceed: (_ groupId: String) -> Void
    let batchDidFail: (_ error: Error, _ groupId: String) -> Void
    let dirtyJournal: MovieNightCloudDirtyJournal
    private let routingIsReady: ((String) -> Bool)?
    private let automaticallySchedule: Bool
    private let eventDidSync: (MovieNightEvent) -> Void
    let planningDidSync: (Set<UUID>) -> Void
    var planningAdmission: (@MainActor ([MovieNightPlanningRecord]) async throws -> MovieNightPlanningAuthority)?
    private var planningRetryCounts: [UUID: Int] = [:]
    var blockedPlanningOperations: Set<UUID> = []
    var activePlanningOperationIDs: Set<UUID> = []
    var blockedCompletionGroups: Set<String> = []
    let pollDidSync: (String, Set<UUID>) -> Void
    var pollAdmission: (@MainActor ([MovieNightPollRecord]) async throws -> MovieNightPlanningAuthority)?
    var pendingPollSaves: [MovieNightPollQueueKey: MovieNightPendingPollSave] = [:]
    var blockedPollOperations: Set<MovieNightPollOperationKey> = []
    var activePollOperationIDs: Set<MovieNightPollOperationKey> = []
    var pollRetryCounts: [MovieNightPollOperationKey: Int] = [:]
    var finalizationAdmission: (@MainActor (MovieNightPollFinalizationPlan) async throws -> MovieNightPlanningAuthority)?
    var finalizationDidSync: (@MainActor (MovieNightPollFinalizationPlan, MovieNightPoll, MovieNightPlanningAuthority) async throws -> Void)?
    var blockedFinalizations: Set<MovieNightPollOperationKey> = []
    var activeFinalization: MovieNightPollOperationKey?
    var finalizationRetryCounts: [MovieNightPollOperationKey: Int] = [:]
    var finalizationTransport: (any MovieNightPollFinalizationCloudWriting)?
    var finalizationIsConfirmed: (@MainActor (MovieNightPollFinalizationPlan) -> Bool)?

    private let debounceNanoseconds: UInt64

    var pendingEventSaves: [MovieNightEventQueueKey: PendingEventSave] = [:]
    var pendingEventDeletes: [MovieNightEventQueueKey: PendingDelete] = [:]

    var pendingResponseSaves: [String: PendingResponseSave] = [:]
    var pendingResponseDeletes: [String: PendingResponseDelete] = [:]

    private var pendingActivitySaves: [UUID: PendingActivitySave] = [:]
    private var pendingActivityDeletes: [UUID: PendingDelete] = [:]

    private var pendingPresetSaves: [UUID: PendingPresetSave] = [:]
    private var pendingPresetDeletes: [UUID: PendingDelete] = [:]

    private var scheduledFlush: Task<Void, Never>?
    private var isFlushing: Bool = false

    init(
        cloudStore: any MovieNightCloudWriting,
        debounce: TimeInterval = 0.8,
        beginSync: @escaping () -> Void,
        endSync: @escaping () -> Void,
        networkIsAvailable: @escaping () -> Bool,
        pendingCountDidChange: @escaping (_ count: Int, _ groupId: String) -> Void,
        batchDidSucceed: @escaping (_ groupId: String) -> Void,
        batchDidFail: @escaping (_ error: Error, _ groupId: String) -> Void,
        dirtyJournal: MovieNightCloudDirtyJournal? = nil,
        routingIsReady: ((String) -> Bool)? = nil,
        automaticallySchedule: Bool = true,
        eventDidSync: @escaping (MovieNightEvent) -> Void = { _ in },
        planningDidSync: @escaping (Set<UUID>) -> Void = { _ in },
        pollDidSync: @escaping (String, Set<UUID>) -> Void = { _, _ in }
    ) {
        self.cloudStore = cloudStore
        self.beginSync = beginSync
        self.endSync = endSync
        self.networkIsAvailable = networkIsAvailable
        self.pendingCountDidChange = pendingCountDidChange
        self.batchDidSucceed = batchDidSucceed
        self.batchDidFail = batchDidFail
        self.dirtyJournal = dirtyJournal ?? .shared
        self.routingIsReady = routingIsReady
        self.automaticallySchedule = automaticallySchedule
        self.eventDidSync = eventDidSync
        self.planningDidSync = planningDidSync
        self.pollDidSync = pollDidSync

        let ns = max(0.05, debounce) * 1_000_000_000
        self.debounceNanoseconds = UInt64(ns)
    }

    // MARK: - Queue API

    func hasPendingCompletion(eventID: UUID, groupID: String, completionID: UUID) -> Bool {
        pendingEventSaves[MovieNightEventQueueKey(groupId: groupID, eventId: eventID)]?.event.completion?.completionID == completionID
    }

    @discardableResult
    func ensureCompletionQueued(_ event: MovieNightEvent) -> Bool {
        let key = MovieNightEventQueueKey(groupId: event.groupId, eventId: event.id)
        if let pending = pendingEventSaves[key], pending.groupId == event.groupId,
           pending.event == event { return true }
        return queueEventSave(event, groupId: event.groupId)
    }

    @discardableResult
    func queueEventSave(_ event: MovieNightEvent, groupId: String, isCreation: Bool = false) -> Bool {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty, event.groupId == gid else { return false }
        let token = UUID()
        let saved: MovieNightEvent
        let entry: MovieNightCloudDirtyJournalEntry
        do {
            entry = try dirtyJournal.recordEventSaveConfirmed(event, groupId: gid, token: token, isCreation: isCreation)
            guard let payload = entry.event else { return false }
            saved = payload
        } catch {
            batchDidFail(error, gid)
            return false
        }
        let key = MovieNightEventQueueKey(groupId: gid, eventId: event.id)
        pendingEventSaves[key] = PendingEventSave(groupId: gid, event: saved, token: token,
            planningRecords: entry.planningRecords ?? [], planningCreation: entry.planningCreation,
            finalizationPlan: entry.finalizationPlan)
        pendingEventDeletes.removeValue(forKey: key)
        publishPendingCount(for: gid)
        scheduleFlush()
        return true
    }

    func queueEventDelete(eventId: UUID, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let key = MovieNightEventQueueKey(groupId: gid, eventId: eventId)
        if pendingEventSaves[key]?.event.completionPayload != nil {
            batchDidFail(MovieNightCompletionError.completionRemovalNotSupported, gid)
            return
        }
        let token = UUID()
        dirtyJournal.recordEventDelete(eventId: eventId, groupId: gid, token: token)
        guard dirtyJournal.lastFailure == nil else {
            if let error = dirtyJournal.lastFailure { batchDidFail(error, gid) }
            return
        }
        pendingEventSaves.removeValue(forKey: key)
        pendingEventDeletes[key] = PendingDelete(groupId: gid, token: token)
        publishPendingCount(for: gid)
        scheduleFlush()
    }

    @discardableResult
    func queueResponseSave(_ response: MovieNightResponse, groupId: String) -> Bool {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return false }
        let token = UUID()
        dirtyJournal.recordResponseSave(response, groupId: gid, token: token)
        guard dirtyJournal.lastFailure == nil else {
            if let error = dirtyJournal.lastFailure { batchDidFail(error, gid) }
            return false
        }
        let key = responseQueueKey(groupID: gid, responseID: response.id)
        pendingResponseSaves[key] = PendingResponseSave(groupId: gid, response: response, token: token)
        pendingResponseDeletes.removeValue(forKey: key)
        publishPendingCount(for: gid)
        scheduleFlush()
        return true
    }

    func queueResponseDelete(eventId: UUID, userId: UUID, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let key = responseQueueKey(groupID: gid, responseID: compositeResponseKey(eventId: eventId, userId: userId))
        let token = UUID()
        dirtyJournal.recordResponseDelete(eventId: eventId, userId: userId, groupId: gid, token: token)
        pendingResponseSaves.removeValue(forKey: key)
        pendingResponseDeletes[key] = PendingResponseDelete(groupId: gid, eventId: eventId, userId: userId, token: token)
        publishPendingCount(for: gid)
        scheduleFlush()
    }

    func queueActivitySave(_ activity: MovieNightActivityEvent, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let token = UUID()
        dirtyJournal.recordActivitySave(activity, groupId: gid, token: token)
        pendingActivitySaves[activity.id] = PendingActivitySave(groupId: gid, activity: activity, token: token)
        pendingActivityDeletes.removeValue(forKey: activity.id)
        publishPendingCount(for: gid)
        scheduleFlush()
    }

    func hasQueuedFinalizationActivity(_ activity: MovieNightActivityEvent) -> Bool {
        guard let pending = pendingActivitySaves[activity.id] else { return false }
        return pending.groupId == activity.groupId && pending.activity == activity
            && pendingActivityDeletes[activity.id] == nil
    }

    /// Called only after the event and activity entries passed one atomic
    /// journal write/read-back. It must not perform another best-effort write.
    func installFinalizationActivity(_ activity: MovieNightActivityEvent, token: UUID) {
        pendingActivitySaves[activity.id] = PendingActivitySave(groupId: activity.groupId,
            activity: activity, token: token)
        pendingActivityDeletes.removeValue(forKey: activity.id)
    }

    func queueActivityDelete(activityId: UUID, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let token = UUID()
        dirtyJournal.recordActivityDelete(activityId: activityId, groupId: gid, token: token)
        pendingActivitySaves.removeValue(forKey: activityId)
        pendingActivityDeletes[activityId] = PendingDelete(groupId: gid, token: token)
        publishPendingCount(for: gid)
        scheduleFlush()
    }


    func queuePresetSave(_ preset: MovieRoulettePreset, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let token = UUID()
        dirtyJournal.recordPresetSave(preset, groupId: gid, token: token)
        pendingPresetSaves[preset.id] = PendingPresetSave(groupId: gid, preset: preset, token: token)
        pendingPresetDeletes.removeValue(forKey: preset.id)
        publishPendingCount(for: gid)
        scheduleFlush()
    }

    func queuePresetDelete(presetId: UUID, groupId: String) {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return }
        let token = UUID()
        dirtyJournal.recordPresetDelete(presetId: presetId, groupId: gid, token: token)
        pendingPresetSaves.removeValue(forKey: presetId)
        pendingPresetDeletes[presetId] = PendingDelete(groupId: gid, token: token)
        publishPendingCount(for: gid)
        scheduleFlush()
    }

    func restorePendingChangesFromJournal() {
        let entries: [MovieNightCloudDirtyJournalEntry]
        do { entries = try dirtyJournal.entriesForAllGroupsConfirmed() }
        catch { batchDidFail(error, ""); return }
        guard !entries.isEmpty else { return }

        var touchedGroupIds: Set<String> = []

        for entry in entries {
            let gid = entry.groupId.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !gid.isEmpty else { continue }
            touchedGroupIds.insert(gid)

            switch (entry.recordType, entry.operation) {
            case (.event, .save):
                guard let event = entry.event else { continue }
                let key = MovieNightEventQueueKey(groupId: gid, eventId: event.id)
                pendingEventSaves[key] = PendingEventSave(groupId: gid, event: event, token: entry.token,
                    planningRecords: entry.planningRecords ?? [], planningCreation: entry.planningCreation,
                    finalizationPlan: entry.finalizationPlan)
                pendingEventDeletes.removeValue(forKey: key)

            case (.event, .delete):
                guard let eventId = UUID(uuidString: entry.recordId) else { continue }
                let key = MovieNightEventQueueKey(groupId: gid, eventId: eventId)
                pendingEventSaves.removeValue(forKey: key)
                pendingEventDeletes[key] = PendingDelete(groupId: gid, token: entry.token)

            case (.response, .save):
                guard let response = entry.response else { continue }
                let key = responseQueueKey(groupID: gid, responseID: response.id)
                pendingResponseSaves[key] = PendingResponseSave(groupId: gid, response: response, token: entry.token,
                    planningRecords: entry.planningRecords ?? [])
                pendingResponseDeletes.removeValue(forKey: key)

            case (.response, .delete):
                guard let eventId = entry.responseEventId, let userId = entry.responseUserId else { continue }
                let key = responseQueueKey(groupID: gid, responseID: compositeResponseKey(eventId: eventId, userId: userId))
                pendingResponseSaves.removeValue(forKey: key)
                pendingResponseDeletes[key] = PendingResponseDelete(
                    groupId: gid,
                    eventId: eventId,
                    userId: userId,
                    token: entry.token
                )

            case (.activity, .save):
                guard let activity = entry.activity else { continue }
                pendingActivitySaves[activity.id] = PendingActivitySave(groupId: gid, activity: activity, token: entry.token)
                pendingActivityDeletes.removeValue(forKey: activity.id)

            case (.activity, .delete):
                guard let activityId = UUID(uuidString: entry.recordId) else { continue }
                pendingActivitySaves.removeValue(forKey: activityId)
                pendingActivityDeletes[activityId] = PendingDelete(groupId: gid, token: entry.token)

            case (.preset, .save):
                guard let preset = entry.preset else { continue }
                pendingPresetSaves[preset.id] = PendingPresetSave(groupId: gid, preset: preset, token: entry.token)
                pendingPresetDeletes.removeValue(forKey: preset.id)

            case (.preset, .delete):
                guard let presetId = UUID(uuidString: entry.recordId) else { continue }
                pendingPresetSaves.removeValue(forKey: presetId)
                pendingPresetDeletes[presetId] = PendingDelete(groupId: gid, token: entry.token)
            case (.poll, .save), (.pollBallot, .save):
                if let first = entry.pollRecords?.first, let key = try? MovieNightPollQueueKey(record: first) {
                    pendingPollSaves[key] = MovieNightPendingPollSave(groupID: entry.groupId, records: entry.pollRecords ?? [], token: entry.token)
                    touchedGroupIds.insert(entry.groupId)
                    blockedPollOperations.formUnion((entry.pollRecords ?? []).filter { $0.sourceRemoved == true }.map(MovieNightPollOperationKey.init))
                }
            case (.poll, .delete), (.pollBallot, .delete):
                // PR 04 retains cancellation/withdrawal as CAS records; hard
                // deletes cannot be invented from an unsupported journal row.
                batchDidFail(MovieNightPollError.unreadable, gid)
            }
        }

        for groupId in touchedGroupIds.sorted() {
            publishPendingCount(for: groupId)
        }

        if !pendingGroupIds().isEmpty {
            scheduleFlush()
        }
    }

    /// Useful for "I just did a bulk change, please push now" moments.
    func flushImmediately() {
        blockedCompletionGroups.removeAll()
        blockedPlanningOperations.removeAll()
        planningRetryCounts.removeAll()
        blockedPollOperations.removeAll()
        pollRetryCounts.removeAll()
        blockedFinalizations.removeAll()
        finalizationRetryCounts.removeAll()
        scheduledFlush?.cancel()
        scheduledFlush = nil
        Task { await self.flushNow() }
    }

    // MARK: - Flush

    /// Heuristik: groupId als UUID => sehr wahrscheinlich eine Sharing/Zone-Gruppe.
    /// Ohne GroupContext dürfen wir **nicht** auf Public DB ausweichen.
    private func requiresGroupContext(_ groupId: String) -> Bool {
        UUID(uuidString: groupId) != nil
    }

    private func isRoutingReady(for groupId: String) -> Bool {
        if let routingIsReady { return routingIsReady(groupId) }
        if GroupContextStore.context(forGroupId: groupId) != nil { return true }
        return !requiresGroupContext(groupId)
    }

    func scheduleFlush() {
        guard automaticallySchedule else { return }
        scheduledFlush?.cancel()
        scheduledFlush = Task { [debounceNanoseconds] in
            do { try await Task.sleep(nanoseconds: debounceNanoseconds) }
            catch { return }
            guard !Task.isCancelled else { return }
            await self.flushNow()
        }
    }

    func cancelScheduledFlush() {
        scheduledFlush?.cancel()
        scheduledFlush = nil
    }

    func flushNow() async {
        if isFlushing { return }
        guard networkIsAvailable() else { return }

        let groupIds = pendingGroupIds().filter { !blockedCompletionGroups.contains($0) }
        guard !groupIds.isEmpty else { return }

        isFlushing = true
        beginSync()
        defer {
            endSync()
            isFlushing = false
        }

        // Flush group-by-group so routing (db/zone) stays simple.
        for gid in groupIds {
            let snapshot = snapshotForGroup(gid).excludingPlanning(blockedPlanningOperations)
                .excludingFinalizations(blockedFinalizations)
            if snapshot.isEmpty && !hasEligiblePolls(groupID: gid) { continue }

            // WICHTIG: Sharing/Zone Gruppen dürfen niemals in die Public DB fallen.
            // Wenn der GroupContext noch nicht geladen ist, behalten wir die Changes lokal
            // und warten auf den nächsten Trigger (SceneActive / groupStore.refresh / manuell).
            guard isRoutingReady(for: gid) else {
                publishPendingCount(for: gid)
                continue
            }

            do {
                // A late rejected ballot must not starve an already claimed
                // result. Both still use this one group flush and dirty queue.
                let ordinarySnapshot = try await sendFinalizations(from: snapshot, groupID: gid)
                try await sendPolls(groupID: gid)
                let batches = ordinarySnapshot.cloudKitModificationBatches(
                    maxItemsPerBatch: Self.maxCloudKitModificationsPerOperation
                )

                for batch in batches {
                    let ordinary = try await sendPlanning(from: batch, groupID: gid)
                    if ordinary.isEmpty { continue }
                    try await cloudStore.modifyBatch(
                        groupId: gid,
                        saveEvents: ordinary.eventsToSave,
                        deleteEventIDs: ordinary.eventIDsToDelete,
                        saveResponses: ordinary.responsesToSave,
                        deleteResponses: ordinary.responsesToDelete,
                        saveActivity: ordinary.activityToSave,
                        deleteActivityIDs: ordinary.activityIDsToDelete,
                        savePresets: ordinary.presetsToSave,
                        deletePresetIDs: ordinary.presetIDsToDelete
                    )

                    try removePendingEntries(from: ordinary)
                    publishPendingCount(for: gid)
                }

                if !pendingEventSaves.values.contains(where: { $0.groupId == gid && ($0.event.completionPayload != nil || !$0.planningRecords.isEmpty || $0.finalizationPlan != nil) }),
                   !pendingResponseSaves.values.contains(where: { $0.groupId == gid && !$0.planningRecords.isEmpty }),
                   !pendingPollSaves.values.contains(where: { $0.groupID == gid }) {
                    batchDidSucceed(gid)
                }

            } catch {
                recordFinalizationDeliveryFailure(error)
                recordPollDeliveryFailure(error)
                let attempted = activePlanningOperationIDs
                for id in attempted {
                    planningRetryCounts[id, default: 0] += 1
                    if error is MovieNightPlanningError || planningRetryCounts[id, default: 0] >= 3 {
                        blockedPlanningOperations.insert(id)
                    }
                }
                activePlanningOperationIDs.removeAll()
                if let failure = error as? MovieNightCompletionError,
                   [.conflict, .invalidPayload, .unsupportedVersion, .completionRemovalNotSupported].contains(failure) {
                    if attempted.isEmpty { blockedCompletionGroups.insert(gid) }
                    else { blockedPlanningOperations.formUnion(attempted) }
                }
                // Keep failed and superseded pending changes so the UI can show "ausstehend"
                // and the next flush can retry only what is still locally pending.
                publishPendingCount(for: gid)
                batchDidFail(error, gid)
                break
            }
        }

        // If new changes arrived during the flush, schedule another pass quickly.
        // Aber nur, wenn es auch wirklich eine Gruppe gibt, die wir aktuell routen können.
        let remainingEligible = pendingGroupIds().filter {
            isRoutingReady(for: $0) && !blockedCompletionGroups.contains($0)
                && (!snapshotForGroup($0).excludingPlanning(blockedPlanningOperations)
                    .excludingFinalizations(blockedFinalizations).isEmpty || hasEligiblePolls(groupID: $0))
        }
        if !remainingEligible.isEmpty {
            scheduleFlush()
        }
    }

    // MARK: - Pending snapshots

    enum GroupSnapshotItem {
        case eventSave(MovieNightEventQueueKey, PendingEventSave)
        case eventDelete(MovieNightEventQueueKey, PendingDelete)
        case responseSave(String, PendingResponseSave)
        case responseDelete(String, PendingResponseDelete)
        case activitySave(UUID, PendingActivitySave)
        case activityDelete(UUID, PendingDelete)
        case presetSave(UUID, PendingPresetSave)
        case presetDelete(UUID, PendingDelete)
    }

    struct GroupSnapshot {
        var eventSaves: [MovieNightEventQueueKey: PendingEventSave]
        var eventDeletes: [MovieNightEventQueueKey: PendingDelete]
        var responseSaves: [String: PendingResponseSave]
        var responseDeletes: [String: PendingResponseDelete]
        var activitySaves: [UUID: PendingActivitySave]
        var activityDeletes: [UUID: PendingDelete]
        var presetSaves: [UUID: PendingPresetSave]
        var presetDeletes: [UUID: PendingDelete]

        init(
            eventSaves: [MovieNightEventQueueKey: PendingEventSave],
            eventDeletes: [MovieNightEventQueueKey: PendingDelete],
            responseSaves: [String: PendingResponseSave],
            responseDeletes: [String: PendingResponseDelete],
            activitySaves: [UUID: PendingActivitySave],
            activityDeletes: [UUID: PendingDelete],
            presetSaves: [UUID: PendingPresetSave],
            presetDeletes: [UUID: PendingDelete]
        ) {
            self.eventSaves = eventSaves
            self.eventDeletes = eventDeletes
            self.responseSaves = responseSaves
            self.responseDeletes = responseDeletes
            self.activitySaves = activitySaves
            self.activityDeletes = activityDeletes
            self.presetSaves = presetSaves
            self.presetDeletes = presetDeletes
        }

        init(items: [GroupSnapshotItem]) {
            self.init(
                eventSaves: [:],
                eventDeletes: [:],
                responseSaves: [:],
                responseDeletes: [:],
                activitySaves: [:],
                activityDeletes: [:],
                presetSaves: [:],
                presetDeletes: [:]
            )

            for item in items {
                switch item {
                case .eventSave(let id, let save):
                    eventSaves[id] = save
                case .eventDelete(let id, let pendingDelete):
                    eventDeletes[id] = pendingDelete
                case .responseSave(let key, let save):
                    responseSaves[key] = save
                case .responseDelete(let key, let pendingDelete):
                    responseDeletes[key] = pendingDelete
                case .activitySave(let id, let save):
                    activitySaves[id] = save
                case .activityDelete(let id, let pendingDelete):
                    activityDeletes[id] = pendingDelete
                case .presetSave(let id, let save):
                    presetSaves[id] = save
                case .presetDelete(let id, let pendingDelete):
                    presetDeletes[id] = pendingDelete
                }
            }
        }

        var isEmpty: Bool {
            eventSaves.isEmpty && eventDeletes.isEmpty && responseSaves.isEmpty && responseDeletes.isEmpty && activitySaves.isEmpty && activityDeletes.isEmpty && presetSaves.isEmpty && presetDeletes.isEmpty
        }

        var eventsToSave: [MovieNightEvent] { eventSaves.values.map { $0.event } }
        var eventIDsToDelete: [UUID] { eventDeletes.keys.map(\.eventId) }

        var responsesToSave: [MovieNightResponse] { responseSaves.values.map { $0.response } }
        var responsesToDelete: [(eventId: UUID, userId: UUID)] { responseDeletes.values.map { ($0.eventId, $0.userId) } }

        var activityToSave: [MovieNightActivityEvent] { activitySaves.values.map { $0.activity } }
        var activityIDsToDelete: [UUID] { Array(activityDeletes.keys) }

        var presetsToSave: [MovieRoulettePreset] { presetSaves.values.map { $0.preset } }
        var presetIDsToDelete: [UUID] { Array(presetDeletes.keys) }

        func cloudKitModificationBatches(maxItemsPerBatch: Int) -> [GroupSnapshot] {
            MovieNightCloudKitModificationBatcher
                .chunks(items: modificationItems, maxItemsPerBatch: maxItemsPerBatch)
                .map { GroupSnapshot(items: $0) }
        }

        private var modificationItems: [GroupSnapshotItem] {
            var items: [GroupSnapshotItem] = []
            items.reserveCapacity(
                eventSaves.count
                + eventDeletes.count
                + responseSaves.count
                + responseDeletes.count
                + activitySaves.count
                + activityDeletes.count
                + presetSaves.count
                + presetDeletes.count
            )

            for (id, save) in eventSaves.sorted(by: { $0.key.eventId.uuidString < $1.key.eventId.uuidString }) {
                items.append(.eventSave(id, save))
            }
            for (id, pendingDelete) in eventDeletes.sorted(by: { $0.key.eventId.uuidString < $1.key.eventId.uuidString }) {
                items.append(.eventDelete(id, pendingDelete))
            }
            for (key, save) in responseSaves.sorted(by: { $0.key < $1.key }) {
                items.append(.responseSave(key, save))
            }
            for (key, pendingDelete) in responseDeletes.sorted(by: { $0.key < $1.key }) {
                items.append(.responseDelete(key, pendingDelete))
            }
            for (id, save) in activitySaves.sorted(by: { $0.key.uuidString < $1.key.uuidString }) {
                items.append(.activitySave(id, save))
            }
            for (id, pendingDelete) in activityDeletes.sorted(by: { $0.key.uuidString < $1.key.uuidString }) {
                items.append(.activityDelete(id, pendingDelete))
            }
            for (id, save) in presetSaves.sorted(by: { $0.key.uuidString < $1.key.uuidString }) {
                items.append(.presetSave(id, save))
            }
            for (id, pendingDelete) in presetDeletes.sorted(by: { $0.key.uuidString < $1.key.uuidString }) {
                items.append(.presetDelete(id, pendingDelete))
            }

            return items
        }
    }

    func removePendingEntries(from snapshot: GroupSnapshot) throws {
        // Only remove entries that have not been superseded during the flush.
        for (id, sent) in snapshot.eventSaves {
            if let current = pendingEventSaves[id], current.token == sent.token {
                try dirtyJournal.removeConfirmed(
                    recordType: .event,
                    recordId: id.eventId.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
                pendingEventSaves.removeValue(forKey: id)
                eventDidSync(sent.event)
                planningDidSync(Set(sent.planningRecords.map(\.id)))
            }
        }
        for (id, sent) in snapshot.eventDeletes {
            if let current = pendingEventDeletes[id], current.token == sent.token {
                try dirtyJournal.removeConfirmed(
                    recordType: .event,
                    recordId: id.eventId.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
                pendingEventDeletes.removeValue(forKey: id)
            }
        }

        for (key, sent) in snapshot.responseSaves {
            if let current = pendingResponseSaves[key], current.token == sent.token {
                try dirtyJournal.removeConfirmed(
                    recordType: .response,
                    recordId: sent.response.id,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
                pendingResponseSaves.removeValue(forKey: key)
                planningDidSync(Set(sent.planningRecords.map(\.id)))
            }
        }
        for (key, sent) in snapshot.responseDeletes {
            if let current = pendingResponseDeletes[key], current.token == sent.token {
                pendingResponseDeletes.removeValue(forKey: key)
                dirtyJournal.remove(
                    recordType: .response,
                    recordId: compositeResponseKey(eventId: sent.eventId, userId: sent.userId),
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
            }
        }

        for (id, sent) in snapshot.activitySaves {
            if let current = pendingActivitySaves[id], current.token == sent.token {
                pendingActivitySaves.removeValue(forKey: id)
                dirtyJournal.remove(
                    recordType: .activity,
                    recordId: id.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
            }
        }
        for (id, sent) in snapshot.activityDeletes {
            if let current = pendingActivityDeletes[id], current.token == sent.token {
                pendingActivityDeletes.removeValue(forKey: id)
                dirtyJournal.remove(
                    recordType: .activity,
                    recordId: id.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
            }
        }

        for (id, sent) in snapshot.presetSaves {
            if let current = pendingPresetSaves[id], current.token == sent.token {
                pendingPresetSaves.removeValue(forKey: id)
                dirtyJournal.remove(
                    recordType: .preset,
                    recordId: id.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
            }
        }
        for (id, sent) in snapshot.presetDeletes {
            if let current = pendingPresetDeletes[id], current.token == sent.token {
                pendingPresetDeletes.removeValue(forKey: id)
                dirtyJournal.remove(
                    recordType: .preset,
                    recordId: id.uuidString,
                    matchingToken: sent.token,
                    groupId: sent.groupId
                )
            }
        }
    }

    private func snapshotForGroup(_ groupId: String) -> GroupSnapshot {
        let eventsToSave = pendingEventSaves.filter { $0.value.groupId == groupId }
        let eventsToDelete = pendingEventDeletes.filter { $0.value.groupId == groupId }
        let responsesToSave = pendingResponseSaves.filter { $0.value.groupId == groupId }
        let responsesToDelete = pendingResponseDeletes.filter { $0.value.groupId == groupId }
        let activityToSave = pendingActivitySaves.filter { $0.value.groupId == groupId }
        let activityToDelete = pendingActivityDeletes.filter { $0.value.groupId == groupId }
        let presetsToSave = pendingPresetSaves.filter { $0.value.groupId == groupId }
        let presetsToDelete = pendingPresetDeletes.filter { $0.value.groupId == groupId }

        return GroupSnapshot(
            eventSaves: eventsToSave,
            eventDeletes: eventsToDelete,
            responseSaves: responsesToSave,
            responseDeletes: responsesToDelete,
            activitySaves: activityToSave,
            activityDeletes: activityToDelete,
            presetSaves: presetsToSave,
            presetDeletes: presetsToDelete
        )
    }

    private func pendingGroupIds() -> [String] {
        var ids: Set<String> = []
        ids.formUnion(pendingEventSaves.values.map { $0.groupId })
        ids.formUnion(pendingEventDeletes.values.map { $0.groupId })
        ids.formUnion(pendingResponseSaves.values.map { $0.groupId })
        ids.formUnion(pendingResponseDeletes.values.map { $0.groupId })
        ids.formUnion(pendingActivitySaves.values.map { $0.groupId })
        ids.formUnion(pendingActivityDeletes.values.map { $0.groupId })
        ids.formUnion(pendingPresetSaves.values.map { $0.groupId })
        ids.formUnion(pendingPresetDeletes.values.map { $0.groupId })
        ids.formUnion(pendingPollSaves.values.map { $0.groupID })
        return ids.sorted()
    }

    func publishPendingCount(for groupId: String) {
        let count = pendingEventSaves.values.filter { $0.groupId == groupId }.count
            + pendingEventDeletes.values.filter { $0.groupId == groupId }.count
            + pendingResponseSaves.values.filter { $0.groupId == groupId }.count
            + pendingResponseDeletes.values.filter { $0.groupId == groupId }.count
            + pendingActivitySaves.values.filter { $0.groupId == groupId }.count
            + pendingActivityDeletes.values.filter { $0.groupId == groupId }.count
            + pendingPresetSaves.values.filter { $0.groupId == groupId }.count
            + pendingPresetDeletes.values.filter { $0.groupId == groupId }.count
            + pendingPollSaves.values.filter { $0.groupID == groupId }.count
        pendingCountDidChange(count, groupId)
    }

    private func compositeResponseKey(eventId: UUID, userId: UUID) -> String {
        "\(eventId.uuidString)_\(userId.uuidString)"
    }

    func responseQueueKey(groupID: String, responseID: String) -> String { groupID + "/" + responseID }
}
