import Foundation

nonisolated enum MovieNightSchedulingMerge {
    /// Absence is not a release operation. Current clients write an explicit
    /// released marker for release, move and cancellation. An old producer's
    /// fieldless open write therefore cannot remove a known fact or opaque data.
    static func preserving(_ stored: MovieNightEvent, in incoming: MovieNightEvent) -> MovieNightEvent {
        guard stored.id == incoming.id, stored.groupId == incoming.groupId else { return incoming }
        guard let payload = stored.schedulingPayload else { return incoming }
        var result = incoming
        if incoming.schedulingPayload == nil || stored.schedulingIssue != nil {
            result.schedulingPayload = payload
        }
        return result
    }
}
