import Foundation

extension MovieNightLocalPersistence {
    nonisolated struct PlanningReceipt: Sendable {
        let record: MovieNightPlanningRecord?
        let snapshot: Snapshot
    }

    /// One non-reentrant read/compare/write/read-back turn in the existing actor.
    func commitPlanning(_ original: MovieNightPlanningCommand, actorID: UUID, activationID: UUID,
                        profileActivationID: UUID, cloudPending: Bool,
                        permit: MovieNightCompletionPermit) throws -> PlanningReceipt {
        try permit.whileValid {
            let command = try decoder.decode(MovieNightPlanningCommand.self, from: encoder.encode(original))
            var snapshot = try loadConfirmed()
            if let saved = snapshot.planningRecords.first(where: { $0.id == command.id }) {
                guard saved.command == command, saved.actorID == actorID else { throw MovieNightPlanningError.conflict }
                return PlanningReceipt(record: saved, snapshot: snapshot)
            }
            guard var events = snapshot.eventsByGroup[command.groupID],
                  let index = events.firstIndex(where: { $0.id == command.eventID }),
                  events[index].groupId == command.groupID else { throw MovieNightPlanningError.conflict }
            let event = events[index]
            guard event.completionPayload == nil else { throw MovieNightPlanningError.conflict }
            let resultEvent: MovieNightEvent?
            let resultResponse: MovieNightResponse?
            let activity: MovieNightActivityEvent
            switch command {
            case .change(let change):
                let next = try change.apply(to: event, actorID: actorID)
                guard next != event else { return PlanningReceipt(record: nil, snapshot: snapshot) }
                resultEvent = next
                resultResponse = nil
                events[index] = next
                snapshot.eventsByGroup[command.groupID] = events
                var editActivity = MovieNightActivityEvent(id: command.id, groupId: command.groupID, kind: .statusChanged,
                    createdAt: change.requestedAt, eventId: event.id, eventStart: next.proposedStart,
                    actorUserId: actorID, actorName: event.proposerName, decision: nil,
                    newStatus: change.scheduling != nil || next.status != event.status ? next.status : nil, note: nil)
                if change.scheduling != nil {
                    editActivity.editPayload = try MovieNightPlanningPayload(MovieNightSchedulingActivity(change: change, result: next))
                } else {
                    let details = try MovieNightEditActivity(change: change, result: next)
                    if details.previousStartMilliseconds != nil || details.changedMovie || details.changedNote {
                        editActivity.editPayload = try MovieNightPlanningPayload(details)
                    }
                }
                activity = editActivity
            case .answer(let answer):
                var responses = snapshot.responsesByGroup[command.groupID] ?? []
                let current = responses.first { $0.eventId == event.id && $0.userId == actorID }
                guard let next = try answer.response(event: event, current: current, actorID: actorID) else {
                    return PlanningReceipt(record: nil, snapshot: snapshot)
                }
                responses.removeAll { $0.eventId == event.id && $0.userId == actorID }
                responses.append(next)
                snapshot.responsesByGroup[command.groupID] = responses
                resultEvent = nil
                resultResponse = next
                activity = MovieNightActivityEvent(id: command.id, groupId: command.groupID, kind: .responded,
                    createdAt: answer.requestedAt, eventId: event.id, eventStart: event.proposedStart,
                    actorUserId: actorID, actorName: answer.userName, decision: answer.decision,
                    newStatus: nil, note: nil)
            }
            var activities = snapshot.activityByGroup[command.groupID] ?? []
            if !activities.contains(where: { $0.id == activity.id }) { activities.append(activity) }
            snapshot.activityByGroup[command.groupID] = Array(activities.suffix(200))
            let record = MovieNightPlanningRecord(schemaVersion: 1, command: command, actorID: actorID,
                activationID: activationID, profileActivationID: profileActivationID, event: resultEvent,
                response: resultResponse, activity: activity, cloudPending: cloudPending)
            try record.validate()
            snapshot.planningRecords.append(record)
            try writeVerified(snapshot)
            return PlanningReceipt(record: record, snapshot: snapshot)
        }
    }

    func acknowledgePlanning(operationIDs: Set<UUID>) throws {
        var snapshot = try loadConfirmed()
        var changed = false
        for index in snapshot.planningRecords.indices where operationIDs.contains(snapshot.planningRecords[index].id) {
            if snapshot.planningRecords[index].cloudPending {
                snapshot.planningRecords[index].cloudPending = false
                changed = true
            }
        }
        if changed { try writeVerified(snapshot) }
    }

    /// Ordinary delayed snapshots cannot erase receipts, pending recovery or
    /// domain data accepted after those snapshots were captured. ACK state has
    /// one owner and cannot be rolled back by an older snapshot either.
    func preservePlanning(stored: Snapshot, incoming: inout Snapshot) throws {
        let incomingIDs = Set(incoming.planningRecords.map(\.id))
        for record in stored.planningRecords {
            if let other = incoming.planningRecords.first(where: { $0.id == record.id }) {
                guard other.command == record.command else { throw MovieNightPlanningError.conflict }
            }
        }
        let removed = Set(incoming.planningRecords.filter { $0.sourceRemoved == true }.map(\.id))
        incoming.planningRecords = stored.planningRecords.map { record in
            var copy = record
            if removed.contains(record.id) { copy.sourceRemoved = true }
            return copy
        }
        for (group, events) in stored.eventsByGroup {
            for event in events {
                let unseen = stored.planningRecords.contains {
                    $0.groupID == group && $0.eventID == event.id && !incomingIDs.contains($0.id)
                }
                var list = incoming.eventsByGroup[group] ?? []
                if let index = list.firstIndex(where: { $0.id == event.id }) {
                    let opaqueScheduling = list[index].schedulingIssue != nil ? list[index].schedulingPayload : nil
                    if unseen, list[index].completionPayload == nil { list[index] = event }
                    else if list[index].planningPayload == nil, event.planningPayload != nil {
                        list[index].planningPayload = event.planningPayload
                    }
                    if event.schedulingIssue == nil, let opaqueScheduling {
                        list[index].schedulingPayload = opaqueScheduling
                    }
                    list[index] = MovieNightSchedulingMerge.preserving(event, in: list[index])
                } else if unseen { list.append(event) }
                incoming.eventsByGroup[group] = list
                if unseen {
                    let responses = incoming.responsesByGroup[group] ?? []
                    let preserved = MovieNightPlanningResponseHistory.preservingMissing(
                        stored.responsesByGroup[group] ?? [], in: responses, forEventID: event.id)
                    if preserved != responses { incoming.responsesByGroup[group] = preserved }
                }
            }
        }
        for record in stored.planningRecords where !incomingIDs.contains(record.id) {
            if let activity = record.activity {
                var list = incoming.activityByGroup[record.groupID] ?? []
                if !list.contains(where: { $0.id == activity.id }) { list.append(activity) }
                incoming.activityByGroup[record.groupID] = Array(list.suffix(200))
            }
            guard let response = record.response,
                  let latest = stored.responsesByGroup[record.groupID]?.first(where: { $0.id == response.id }) else { continue }
            var list = incoming.responsesByGroup[record.groupID] ?? []
            list.removeAll { $0.id == response.id }
            list.append(latest)
            incoming.responsesByGroup[record.groupID] = list
        }
        for record in incoming.planningRecords where record.sourceRemoved == true {
            incoming.eventsByGroup[record.groupID]?.removeAll { $0.id == record.eventID && $0.completionPayload == nil }
        }
    }
}
