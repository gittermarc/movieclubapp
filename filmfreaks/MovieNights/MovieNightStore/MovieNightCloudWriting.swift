import Foundation

@MainActor
protocol MovieNightCloudWriting {
    func savePlanningChanges(_ records: [MovieNightPlanningRecord], finalEvent: MovieNightEvent,
                             creation: MovieNightEvent?, isCurrent: @escaping @MainActor () -> Bool) async throws
    func modifyBatch(groupId: String, saveEvents: [MovieNightEvent], deleteEventIDs: [UUID],
                     saveResponses: [MovieNightResponse], deleteResponses: [(eventId: UUID, userId: UUID)],
                     saveActivity: [MovieNightActivityEvent], deleteActivityIDs: [UUID],
                     savePresets: [MovieRoulettePreset], deletePresetIDs: [UUID]) async throws
}

extension MovieNightCloudWriting {
    func savePlanningChanges(_ records: [MovieNightPlanningRecord], finalEvent: MovieNightEvent,
                             creation: MovieNightEvent?, isCurrent: @escaping @MainActor () -> Bool) async throws {
        throw MovieNightPlanningError.unreadable
    }
}

extension CloudKitMovieNightStore: MovieNightCloudWriting {}
