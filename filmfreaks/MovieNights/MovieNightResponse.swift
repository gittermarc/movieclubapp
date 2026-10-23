//
//  MovieNightResponse.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation

/// A per-user response to a movie night proposal.
///
/// There should be at most one response per (eventId, userId).
/// New writes carry the exact displayed term; legacy reads never migrate data.
nonisolated struct MovieNightResponse: Identifiable, Codable, Equatable, Hashable, Sendable {

    nonisolated enum Decision: String, Codable, CaseIterable, Sendable {
        case pending
        case accepted
        case declined
    }

    var eventId: UUID
    var userId: UUID
    var userName: String

    var decision: Decision
    var respondedAt: Date
    var answerContextPayload: MovieNightPlanningPayload?

    /// Stable composite ID, useful for SwiftUI Lists.
    var id: String { "\(eventId.uuidString)_\(userId.uuidString)" }

    private enum CodingKeys: String, CodingKey {
        case eventId
        case userId
        case userName
        case decision
        case respondedAt
        case answerContextPayload
    }

    init(
        eventId: UUID,
        userId: UUID,
        userName: String,
        decision: Decision,
        respondedAt: Date = .now,
        answerContextPayload: MovieNightPlanningPayload? = nil
    ) {
        self.eventId = eventId
        self.userId = userId
        self.userName = userName
        self.decision = decision
        self.respondedAt = respondedAt
        self.answerContextPayload = answerContextPayload
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        eventId = try c.decode(UUID.self, forKey: .eventId)
        userId = try c.decode(UUID.self, forKey: .userId)
        userName = try c.decode(String.self, forKey: .userName)
        decision = try c.decode(Decision.self, forKey: .decision)
        respondedAt = try c.decode(Date.self, forKey: .respondedAt)
        answerContextPayload = c.contains(.answerContextPayload)
            ? try c.decode(MovieNightPlanningPayload.self, forKey: .answerContextPayload) : nil
    }
}
