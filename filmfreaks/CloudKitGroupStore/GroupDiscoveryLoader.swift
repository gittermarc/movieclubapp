import Foundation

@MainActor
enum GroupDiscoveryLoader {
    static func loadScope(
        _ scope: GroupScope,
        reader: any GroupDiscoveryReading,
        cached: [GroupContext],
        isCurrent: () -> Bool
    ) async -> GroupDiscoveryScopeResult {
        var result = GroupDiscoveryScopeResult(scope: scope)
        do {
            let zones = try await reader.zones(in: scope)
            guard isCurrent() else { return result }
            var seenIDs: Set<String> = []
            for zone in zones {
                guard let groupID = GroupDiscoveryValidation.groupID(in: zone) else { continue }
                guard seenIDs.insert(groupID).inserted else { continue }
                let previous = cached.first { $0.id == groupID && $0.scope == scope &&
                    $0.zoneName == zone.zoneName && $0.ownerName == zone.ownerName }
                do {
                    let context = try await reader.root(in: zone, scope: scope)
                    guard isCurrent() else { return result }
                    guard GroupDiscoveryValidation.isValid(context), context.id == groupID,
                          context.scope == scope, context.zoneName == zone.zoneName,
                          context.ownerName == zone.ownerName else {
                        throw GroupDiscoveryFailure(kind: .other, message: "Die geladene Gruppe hat keine gültige Cloud-Adresse.")
                    }
                    result.entries.append(GroupDiscoveryEntry(context: context, availability: .verified))
                } catch {
                    guard isCurrent() else { return result }
                    let problem = GroupDiscoveryFailure.describing(error)
                    result.rootProblems[groupID] = problem
                    let unavailable = problem.kind == .missing || problem.kind == .permissionDenied
                    if let previous {
                        result.entries.append(GroupDiscoveryEntry(context: previous,
                                                                  availability: unavailable ? .unavailable : .lastKnown,
                                                                  problem: problem))
                    }
                    if problem.kind != .missing { result.problems.append(problem) }
                }
            }
            for context in cached where !seenIDs.contains(context.id) {
                result.entries.append(GroupDiscoveryEntry(context: context, availability: .unavailable,
                    problem: GroupDiscoveryFailure(kind: .missing, message: "Die Gruppe ist in diesem iCloud-Account nicht mehr verfügbar.")))
            }
            result.isComplete = result.problems.isEmpty
        } catch {
            guard isCurrent() else { return result }
            let problem = GroupDiscoveryFailure.describing(error)
            result.problems = [problem]
            result.entries = cached.map {
                GroupDiscoveryEntry(context: $0, availability: problem.kind == .permissionDenied ? .unavailable : .lastKnown,
                                    problem: problem)
            }
        }
        result.entries.sort { $0.context.name.localizedCaseInsensitiveCompare($1.context.name) == .orderedAscending }
        return result
    }
}
