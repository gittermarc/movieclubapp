import Foundation

/// A snapshot predating an accepted operation is not proof that the event's
/// historical answers were deleted. The persistence actor supplies one group
/// and an event still present on disk; current snapshots bypass this helper.
nonisolated enum MovieNightPlanningResponseHistory {
    static func preservingMissing(_ stored: [MovieNightResponse], in incoming: [MovieNightResponse],
                                  forEventID eventID: UUID) -> [MovieNightResponse] {
        var result = incoming
        var identities = Set(incoming.map(\.id))
        for response in stored where response.eventId == eventID {
            if identities.insert(response.id).inserted { result.append(response) }
        }
        return result
    }
}
