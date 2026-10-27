import Foundation

nonisolated extension MovieNightActivityEvent {
    private enum CodingKeys: String, CodingKey {
        case id, groupId, kind, createdAt, eventId, eventStart, actorUserId, actorName
        case decision, newStatus, note, editPayload
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        groupId = try c.decode(String.self, forKey: .groupId)
        kind = try c.decode(Kind.self, forKey: .kind)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        eventId = try c.decode(UUID.self, forKey: .eventId)
        eventStart = try c.decode(Date.self, forKey: .eventStart)
        actorUserId = try c.decode(UUID.self, forKey: .actorUserId)
        actorName = try c.decode(String.self, forKey: .actorName)
        decision = try c.decodeIfPresent(MovieNightResponse.Decision.self, forKey: .decision)
        newStatus = try c.decodeIfPresent(MovieNightEvent.Status.self, forKey: .newStatus)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        editPayload = c.contains(.editPayload) ? try c.decode(MovieNightPlanningPayload.self, forKey: .editPayload) : nil
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(groupId, forKey: .groupId)
        try c.encode(kind, forKey: .kind)
        try c.encode(createdAt, forKey: .createdAt)
        try c.encode(eventId, forKey: .eventId)
        try c.encode(eventStart, forKey: .eventStart)
        try c.encode(actorUserId, forKey: .actorUserId)
        try c.encode(actorName, forKey: .actorName)
        try c.encodeIfPresent(decision, forKey: .decision)
        try c.encodeIfPresent(newStatus, forKey: .newStatus)
        try c.encodeIfPresent(note, forKey: .note)
        try c.encodeIfPresent(editPayload, forKey: .editPayload)
    }
}
