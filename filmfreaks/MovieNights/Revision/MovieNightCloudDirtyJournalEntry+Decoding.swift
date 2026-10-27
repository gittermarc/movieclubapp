import Foundation

nonisolated extension MovieNightCloudDirtyJournalEntry {
    private enum CodingKeys: String, CodingKey {
        case groupId, recordType, recordId, operation, token, updatedAt
        case event, response, responseEventId, responseUserId, activity, preset
        case planningRecords, planningCreation, pollRecords, finalizationPlan
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(groupId: try c.decode(String.self, forKey: .groupId),
            recordType: try c.decode(MovieNightCloudDirtyJournalRecordType.self, forKey: .recordType),
            recordId: try c.decode(String.self, forKey: .recordId),
            operation: try c.decode(MovieNightCloudDirtyJournalOperation.self, forKey: .operation),
            token: try c.decode(UUID.self, forKey: .token), updatedAt: try c.decode(Date.self, forKey: .updatedAt),
            event: try c.decodeIfPresent(MovieNightEvent.self, forKey: .event),
            response: try c.decodeIfPresent(MovieNightResponse.self, forKey: .response),
            responseEventId: try c.decodeIfPresent(UUID.self, forKey: .responseEventId),
            responseUserId: try c.decodeIfPresent(UUID.self, forKey: .responseUserId),
            activity: try c.decodeIfPresent(MovieNightActivityEvent.self, forKey: .activity),
            preset: try c.decodeIfPresent(MovieRoulettePreset.self, forKey: .preset),
            planningRecords: c.contains(.planningRecords) ? try c.decode([MovieNightPlanningRecord].self, forKey: .planningRecords) : nil,
            planningCreation: c.contains(.planningCreation) ? try c.decode(MovieNightEvent.self, forKey: .planningCreation) : nil,
            pollRecords: c.contains(.pollRecords) ? try c.decode([MovieNightPollRecord].self, forKey: .pollRecords) : nil)
        finalizationPlan = c.contains(.finalizationPlan)
            ? try c.decode(MovieNightPollFinalizationPlan.self, forKey: .finalizationPlan) : nil
        if let plan = finalizationPlan {
            try plan.validate()
            guard recordType == .event, operation == .save, groupId == plan.baseline.groupId,
                  event == plan.resultEvent, recordId == plan.resultEvent.id.uuidString,
                  planningRecords == nil, planningCreation == nil, pollRecords == nil else {
                throw MovieNightPollError.unreadable
            }
        }
        let ids = (planningRecords ?? []).map(\.id)
        guard Set(ids).count == ids.count else { throw MovieNightPlanningError.unreadable }
        for record in planningRecords ?? [] {
            try record.validate()
            guard record.groupID == groupId, record.eventID == (event?.id ?? response?.eventId) else {
                throw MovieNightPlanningError.unreadable
            }
        }
        if recordType == .poll || recordType == .pollBallot {
            guard operation == .save, let records = pollRecords, !records.isEmpty,
                  Set(records.map(\.id)).count == records.count,
                  event == nil, response == nil, responseEventId == nil, responseUserId == nil,
                  activity == nil, preset == nil, planningRecords == nil, planningCreation == nil else {
                throw MovieNightPollError.unreadable
            }
            for record in records {
                try record.validate()
                let key = try MovieNightPollQueueKey(record: record)
                guard key.groupID == groupId, key.recordType == recordType, key.recordID == recordId else {
                    throw MovieNightPollError.unreadable
                }
            }
        } else if pollRecords != nil { throw MovieNightPollError.unreadable }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(groupId, forKey: .groupId)
        try c.encode(recordType, forKey: .recordType)
        try c.encode(recordId, forKey: .recordId)
        try c.encode(operation, forKey: .operation)
        try c.encode(token, forKey: .token)
        try c.encode(updatedAt, forKey: .updatedAt)
        try c.encodeIfPresent(event, forKey: .event)
        try c.encodeIfPresent(response, forKey: .response)
        try c.encodeIfPresent(responseEventId, forKey: .responseEventId)
        try c.encodeIfPresent(responseUserId, forKey: .responseUserId)
        try c.encodeIfPresent(activity, forKey: .activity)
        try c.encodeIfPresent(preset, forKey: .preset)
        try c.encodeIfPresent(planningRecords, forKey: .planningRecords)
        try c.encodeIfPresent(planningCreation, forKey: .planningCreation)
        try c.encodeIfPresent(pollRecords, forKey: .pollRecords)
        try c.encodeIfPresent(finalizationPlan, forKey: .finalizationPlan)
    }
}
