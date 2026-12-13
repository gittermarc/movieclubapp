#if DEBUG
import Foundation

/// The isolated session files serve as the local transport. Only the stores'
/// ordinary refresh paths may merge these values and publish read evidence.
@MainActor
struct AppShellUITestReminderReader: MemberCloudReading, MovieNightCloudReading {
    let persistence: PersistenceManager
    let nights: MovieNightLocalPersistence

    func fetchMembers(forGroupId groupId: String) async throws -> [CloudKitUserStore.CloudMember] {
        // A missing/unreadable file must fail the read, never prove an empty roster.
        persistence.flushPendingWritesForTesting()
        let url = persistence.fileURLForTesting(kind: .users, groupId: groupId)
        let members = try JSONDecoder().decode([User].self, from: Data(contentsOf: url))
        return members.map { .init(id: $0.id, name: $0.name, avatarVersion: $0.avatarVersion) }
    }

    func fetchMovieNightSnapshot(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightSnapshot {
        let snapshot = try await nights.loadConfirmed()
        guard let events = snapshot.eventsByGroup[groupId], events.allSatisfy({ $0.groupId == groupId }) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return .init(events: events, responses: snapshot.responsesByGroup[groupId] ?? [],
            activity: snapshot.activityByGroup[groupId] ?? [], presets: snapshot.presetsByGroup[groupId] ?? [])
    }

    func fetchMovieNightChanges(forGroupId groupId: String) async throws -> CloudKitMovieNightStore.MovieNightChanges {
        let snapshot = try await fetchMovieNightSnapshot(forGroupId: groupId)
        return .init(changedEvents: snapshot.events, deletedEventIDs: [],
            changedResponses: snapshot.responses, deletedResponseIDs: [],
            changedActivity: snapshot.activity, deletedActivityIDs: [],
            changedPresets: snapshot.presets, deletedPresetIDs: [], isInitial: true)
    }
}
#endif
