import CloudKit
import Foundation

@MainActor
enum MovieNightPlanningRecordCodec {
    /// Strict decoding for a write baseline; missing fields are never empty success.
    static func event(_ record: CKRecord, groupID: String) throws -> MovieNightEvent {
        guard record.recordType == "MovieNightEvent", record["groupId"] as? String == groupID,
              let id = UUID(uuidString: record.recordID.recordName),
              let start = record["proposedStart"] as? Date,
              let created = record["createdAt"] as? Date, let updated = record["updatedAt"] as? Date,
              let actorRaw = record["proposerUserId"] as? String, let actor = UUID(uuidString: actorRaw),
              let name = record["proposerName"] as? String,
              let statusRaw = record["status"] as? String, let status = MovieNightEvent.Status(rawValue: statusRaw)
        else { throw MovieNightPlanningError.unreadable }
        if record["note"] != nil, !(record["note"] is String) { throw MovieNightPlanningError.unreadable }
        var movie: MovieNightMovieRef?
        if ["movieId", "movieTitle", "movieYear", "moviePosterPath", "movieTmdbId"].contains(where: { record[$0] != nil }) {
            guard let raw = record["movieId"] as? String else { throw MovieNightPlanningError.unreadable }
            guard let movieID = UUID(uuidString: raw), let title = record["movieTitle"] as? String,
                  let year = record["movieYear"] as? String else { throw MovieNightPlanningError.unreadable }
            if record["moviePosterPath"] != nil, !(record["moviePosterPath"] is String) { throw MovieNightPlanningError.unreadable }
            if record["movieTmdbId"] != nil, !(record["movieTmdbId"] is NSNumber) { throw MovieNightPlanningError.unreadable }
            movie = MovieNightMovieRef(movieId: movieID, title: title, year: year,
                posterPath: record["moviePosterPath"] as? String, tmdbId: (record["movieTmdbId"] as? NSNumber)?.intValue)
        }
        return MovieNightEvent(id: id, groupId: groupID, proposedStart: start, createdAt: created, updatedAt: updated,
            proposerUserId: actor, proposerName: name, suggestedMovie: movie, note: record["note"] as? String,
            status: status, completionPayload: MovieNightCloudCompletionField.decode(record),
            planningPayload: MovieNightCloudPlanningField.decode(record, key: MovieNightCloudPlanningField.event),
            schedulingPayload: MovieNightCloudSchedulingField.decode(record))
    }
}
