//
//  MovieNightEvent.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation

/// A group event; completion is independent of the three legacy status values.
nonisolated struct MovieNightEvent: Identifiable, Codable, Equatable, Hashable, Sendable {

    nonisolated enum Status: String, Codable, CaseIterable, Sendable {
        case open
        case scheduled
        case cancelled
    }

    var id: UUID
    var groupId: String
    var proposedStart: Date

    var createdAt: Date
    var updatedAt: Date

    var proposerUserId: UUID
    var proposerName: String

    /// Optional movie picked from the current group backlog.
    var suggestedMovie: MovieNightMovieRef?

    var note: String?
    var status: Status
    var completionPayload: MovieNightCompletionPayload?
    var planningPayload: MovieNightPlanningPayload?
    var schedulingPayload: MovieNightPlanningPayload?

    init(
        id: UUID = UUID(),
        groupId: String,
        proposedStart: Date,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        proposerUserId: UUID,
        proposerName: String,
        suggestedMovie: MovieNightMovieRef? = nil,
        note: String? = nil,
        status: Status = .open,
        completionPayload: MovieNightCompletionPayload? = nil,
        planningPayload: MovieNightPlanningPayload? = nil,
        schedulingPayload: MovieNightPlanningPayload? = nil
    ) {
        self.id = id
        self.groupId = groupId
        self.proposedStart = proposedStart
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.proposerUserId = proposerUserId
        self.proposerName = proposerName
        self.suggestedMovie = suggestedMovie
        self.note = note
        self.status = status
        self.completionPayload = completionPayload
        self.planningPayload = planningPayload
        self.schedulingPayload = schedulingPayload
    }

    private enum CodingKeys: String, CodingKey {
        case id, groupId, proposedStart, createdAt, updatedAt, proposerUserId
        case proposerName, suggestedMovie, note, status, completionPayload, planningPayload, schedulingPayload
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        groupId = try c.decode(String.self, forKey: .groupId)
        proposedStart = try c.decode(Date.self, forKey: .proposedStart)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
        updatedAt = try c.decode(Date.self, forKey: .updatedAt)
        proposerUserId = try c.decode(UUID.self, forKey: .proposerUserId)
        proposerName = try c.decode(String.self, forKey: .proposerName)
        suggestedMovie = try c.decodeIfPresent(MovieNightMovieRef.self, forKey: .suggestedMovie)
        note = try c.decodeIfPresent(String.self, forKey: .note)
        status = try c.decode(Status.self, forKey: .status)
        completionPayload = c.contains(.completionPayload)
            ? try c.decode(MovieNightCompletionPayload.self, forKey: .completionPayload) : nil
        planningPayload = c.contains(.planningPayload)
            ? try c.decode(MovieNightPlanningPayload.self, forKey: .planningPayload) : nil
        schedulingPayload = c.contains(.schedulingPayload)
            ? try c.decode(MovieNightPlanningPayload.self, forKey: .schedulingPayload) : nil
    }

    var completion: MovieNightCompletion? {
        try? completionPayload?.value(eventID: id, groupID: groupId)
    }

    var completionIssue: String? {
        guard let completionPayload else { return nil }
        do { _ = try completionPayload.value(eventID: id, groupID: groupId); return nil }
        catch { return error.localizedDescription }
    }

    var permitsProposalActions: Bool { completionPayload == nil }

    var phaseTitle: String {
        if completion != nil { return "Abgeschlossen" }
        if completionPayload != nil { return "Abschluss nicht lesbar" }
        if status == .cancelled { return "Abgesagt" }
        if schedulingIssue != nil { return "Festlegung nicht lesbar" }
        if hasExplicitScheduling { return "Festgelegt" }
        switch status {
        case .open: return "Vorschlag"
        case .scheduled: return "Geplant"
        case .cancelled: return "Abgesagt"
        }
    }
}

extension MovieNightEvent {
    func startOfDay(calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: proposedStart)
    }
}
