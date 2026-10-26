//
//  MovieNightStore+UIHelpers.swift
//  filmfreaks
//
//  Read-oriented helpers retained from MovieNightStore.swift (MOVIENIGHT-STORE-RESPONSIBILITY-SPLIT-1)
//

import Foundation

extension MovieNightStore {

    // MARK: - Read API

    func events(for groupId: String) -> [MovieNightEvent] {
        (eventsByGroup[groupId] ?? []).sorted(by: { $0.proposedStart < $1.proposedStart })
    }

    func upcomingEvents(for groupId: String, now: Date = .now) -> [MovieNightEvent] {
        events(for: groupId).filter { $0.proposedStart >= now && $0.status != .cancelled && $0.completionPayload == nil }
    }

    func pastEvents(for groupId: String, now: Date = .now) -> [MovieNightEvent] {
        events(for: groupId).filter { $0.proposedStart < now && $0.status != .cancelled }
    }

    func responses(for groupId: String, eventId: UUID) -> [MovieNightResponse] {
        (responsesByGroup[groupId] ?? []).filter { $0.eventId == eventId }
    }

    func response(for groupId: String, eventId: UUID, userId: UUID) -> MovieNightResponse? {
        (responsesByGroup[groupId] ?? []).first { $0.eventId == eventId && $0.userId == userId }
    }

    func activityEvents(for groupId: String) -> [MovieNightActivityEvent] {
        (activityByGroup[groupId] ?? []).sorted(by: { $0.createdAt > $1.createdAt })
    }

    func roulettePreset(for groupId: String, presetId: UUID) -> MovieRoulettePreset? {
        roulettePresets(for: groupId).first(where: { $0.id == presetId })
    }
}
