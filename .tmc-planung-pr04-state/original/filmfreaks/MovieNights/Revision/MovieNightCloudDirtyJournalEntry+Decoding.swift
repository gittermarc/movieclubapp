import Foundation

extension MovieNightCloudDirtyJournalEntry {
    private enum CodingKeys: String, CodingKey {
        case groupId, recordType, recordId, operation, token, updatedAt
        case event, response, responseEventId, responseUserId, activity, preset
        case planningRecords, planningCreation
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
            planningCreation: c.contains(.planningCreation) ? try c.decode(MovieNightEvent.self, forKey: .planningCreation) : nil)
        let ids = (planningRecords ?? []).map(\.id)
        guard Set(ids).count == ids.count else { throw MovieNightPlanningError.unreadable }
        for record in planningRecords ?? [] {
            try record.validate()
            guard record.groupID == groupId, record.eventID == (event?.id ?? response?.eventId) else {
                throw MovieNightPlanningError.unreadable
            }
        }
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
    }
}
