//
//  MovieNightStore+CloudRefresh.swift
//  filmfreaks
//
//  Split from MovieNightStore+CloudFlush.swift (MOVIENIGHT-STORE-RESPONSIBILITY-SPLIT-1)
//

import Foundation

extension MovieNightStore {

    // MARK: - Cloud merge helpers

    @discardableResult
    func applyCloudChanges(_ delta: CloudKitMovieNightStore.MovieNightChanges, groupId: String) -> Bool {
        let accepted = mergeEvents(delta.changedEvents, deleted: delta.deletedEventIDs, groupId: groupId)
        mergeResponses(delta.changedResponses, deleted: delta.deletedResponseIDs, groupId: groupId)
        mergeActivity(delta.changedActivity, deleted: delta.deletedActivityIDs, groupId: groupId)
        mergeRoulettePresets(delta.changedPresets, deleted: delta.deletedPresetIDs, groupId: groupId)
        overlayPendingPlanning(groupID: groupId)
        return accepted
    }

    @discardableResult
    func applyCloudSnapshot(_ snapshot: CloudKitMovieNightStore.MovieNightSnapshot, groupId: String) -> Bool {
        // Snapshot path is mainly for legacy/public groups.
        // We merge in a way that never deletes local-only data.
        let accepted = mergeEvents(snapshot.events, deleted: [], groupId: groupId)
        mergeResponses(snapshot.responses, deleted: [], groupId: groupId)
        mergeActivity(snapshot.activity, deleted: [], groupId: groupId)
        mergeRoulettePresets(snapshot.presets, deleted: [], groupId: groupId)
        overlayPendingPlanning(groupID: groupId)
        return accepted
    }

    @discardableResult
    func mergeEvents(_ changed: [MovieNightEvent], deleted: [UUID], groupId: String) -> Bool {
        var accepted = true
        var current = eventsByGroup[groupId] ?? []
        var byId: [UUID: MovieNightEvent] = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })

        for event in changed {
            guard event.groupId == groupId else {
                completionIssuesByEvent[event.id] = MovieNightCompletionError.invalidPayload.localizedDescription
                accepted = false
                continue
            }
            if let local = byId[event.id] {
                do {
                    var newest = try MovieNightPlanningMerge.preferred(local: local, remote: event, records: planningRecords)
                    if local.completionPayload == nil, let payload = event.completionPayload {
                        newest.completionPayload = payload
                    }
                    // Compare two present facts before selecting ordinary fields.
                    _ = try MovieNightCompletionMerge.preserving(local, in: event)
                    byId[event.id] = try MovieNightCompletionMerge.preserving(local, in: newest)
                    if let merged = byId[event.id] {
                        byId[event.id] = MovieNightSchedulingMerge.preserving(local, in: merged)
                    }
                    if byId[event.id]?.planningPayload == nil, let payload = local.planningPayload {
                        byId[event.id]?.planningPayload = payload
                    }
                } catch {
                    completionIssuesByEvent[event.id] = error.localizedDescription
                    accepted = false
                    continue
                }
            } else {
                byId[event.id] = event
            }
            if let issue = byId[event.id]?.completionIssue {
                completionIssuesByEvent[event.id] = issue
                accepted = false
            } else if event.completionPayload != nil {
                completionIssuesByEvent.removeValue(forKey: event.id)
            }
            if let issue = byId[event.id]?.planningIssue {
                planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupId, eventId: event.id)] = issue
                accepted = false
            }
            if let issue = byId[event.id]?.schedulingIssue {
                planningIssuesByEvent[MovieNightEventQueueKey(groupId: groupId, eventId: event.id)] = issue
                accepted = false
            }
        }

        for id in deleted {
            if byId[id]?.completionPayload != nil {
                completionIssuesByEvent[id] = MovieNightCompletionError.completionRemovalNotSupported.localizedDescription
                accepted = false
                continue
            }
            recordPlanningSourceRemoval(groupID: groupId, eventID: id)
            reminderDomainDidChange?(.eventRemoved(groupID: groupId, eventID: id))
            byId.removeValue(forKey: id)
        }

        current = Array(byId.values)
        current.sort(by: { $0.proposedStart < $1.proposedStart })
        eventsByGroup[groupId] = current
        return accepted
    }

    func mergeResponses(_ changed: [MovieNightResponse], deleted: [String], groupId: String) {
        let current = responsesByGroup[groupId] ?? []
        var byId: [String: MovieNightResponse] = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })

        for response in changed {
            if let local = byId[response.id] {
                if let event = eventsByGroup[groupId]?.first(where: { $0.id == response.eventId }) {
                    guard MovieNightEffectiveResponses.prefers(MovieNightEffectiveResponses.project(event: event, response: response), at: response.respondedAt,
                        over: MovieNightEffectiveResponses.project(event: event, response: local), at: local.respondedAt) else { continue }
                } else if local.respondedAt >= response.respondedAt {
                    continue
                }
            }
            byId[response.id] = response
        }

        for id in deleted {
            byId.removeValue(forKey: id)
        }

        responsesByGroup[groupId] = Array(byId.values)
    }

    func mergeActivity(_ changed: [MovieNightActivityEvent], deleted: [UUID], groupId: String) {
        var current = activityByGroup[groupId] ?? []
        var byId: [UUID: MovieNightActivityEvent] = Dictionary(uniqueKeysWithValues: current.map { ($0.id, $0) })

        for activity in changed {
            byId[activity.id] = activity
        }

        for id in deleted {
            byId.removeValue(forKey: id)
        }

        current = Array(byId.values)
        current.sort(by: { $0.createdAt > $1.createdAt })
        if current.count > 200 {
            current = Array(current.prefix(200))
        }
        activityByGroup[groupId] = current
    }
}
