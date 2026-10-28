import Foundation

/// Attempt leases outlive window claims and failed checkpoints. Reclaiming the
/// same work never silently acquires fresh profile/source authority.
@MainActor
final class MovieNightReminderOpeningAttempts {
    private var sessions: [UUID: MovieNightReminderOpeningSession] = [:]

    func session(for request: AppPushInbox.Request, movies: MovieStore,
                 users: UserStore, nights: MovieNightStore,
                 owner: MovieNightReminderProcessOwner?) -> MovieNightReminderOpeningSession? {
        guard let origin = request.personalReminder else { return nil }
        if let session = sessions[request.id] { return session }
        let session = MovieNightReminderOpeningSession(origin: origin, movies: movies,
            users: users, nights: nights, owner: owner)
        sessions[request.id] = session
        return session
    }

    func complete(requestID: UUID) { sessions.removeValue(forKey: requestID) }
}
