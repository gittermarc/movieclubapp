import Foundation
@testable import filmfreaks

@MainActor
enum CompletionTestData {
    static let group = "completion-club"
    static let actor = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
    static let date = Date(timeIntervalSince1970: 1_790_000_000)

    static func event(id: UUID = UUID(), status: MovieNightEvent.Status = .scheduled) -> MovieNightEvent {
        MovieNightEvent(id: id, groupId: group, proposedStart: date, createdAt: date,
            updatedAt: date, proposerUserId: actor, proposerName: "Gleicher Anzeigename", status: status)
    }

    static func completion(for event: MovieNightEvent, id: UUID = UUID(),
                           movie: MovieNightMovieRef? = nil) -> MovieNightCompletion {
        MovieNightCompletion(completionID: id, eventID: event.id, groupID: event.groupId,
            completedAt: date.addingTimeInterval(600), actorUserID: actor,
            watchedDate: date.addingTimeInterval(-86_400), actualMovie: movie, location: "Heimkino")
    }

    static func completed(_ event: MovieNightEvent, completion: MovieNightCompletion? = nil) throws -> MovieNightEvent {
        var result = event
        result.completionPayload = try MovieNightCompletionPayload(completion ?? self.completion(for: event))
        return result
    }

    static func snapshot(_ events: [MovieNightEvent], version: Int = 3) -> MovieNightLocalPersistence.Snapshot {
        .init(schemaVersion: version, savedAt: date, eventsByGroup: [group: events],
              responsesByGroup: [:], activityByGroup: [:], presetsByGroup: [:])
    }

    static func encode<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(value)
    }

    static func decode<T: Decodable>(_ type: T.Type, data: Data) throws -> T {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(type, from: data)
    }
}
