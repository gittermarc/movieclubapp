import Foundation

/// One public poster. Different local films may legitimately use the same
/// artwork. Use the largest requested target for their one shared transfer.
nonisolated struct YearInReviewPosterDownload: Sendable {
    typealias Request = YearInReviewImageRequest
    let id = UUID()
    let url: URL
    let target: ImagePixelSize
    let receivers: [Request]

    private init?(path: String, requests: [Request]) {
        guard let checked = YearInReviewImagePath.checked(path),
              let largest = requests.max(by: { lhs, rhs in
                  let a = lhs.spec.target
                  let b = rhs.spec.target
                  return a.width == b.width ? a.height < b.height : a.width < b.width
              }),
              let url = largest.spec.posterURLs(path: checked).first else { return nil }
        self.url = url
        target = largest.spec.target
        receivers = requests
    }

    /// Bounded by the PR01 scene limit. Never consider next-scene keys,
    /// successful local hits, backdrops or portraits. Keep display order.
    static func offers(in scene: YearInReviewImageScene, missing: [Request: String]) -> [Self] {
        var order: [String] = []
        var grouped: [String: [Request]] = [:]
        for request in scene.requests where request.spec.kind == .poster {
            guard let path = YearInReviewImagePath.checked(missing[request]) else { continue }
            if grouped[path] == nil { order.append(path) }
            grouped[path, default: []].append(request)
        }
        return order.prefix(5).compactMap { Self(path: $0, requests: grouped[$0] ?? []) }
    }
}

/// One explicit action. Consumption and failure status never follow a change
/// of ticket, even if a later page displays the same local films.
@MainActor
struct YearInReviewPosterBatch {
    private var pending: [YearInReviewImageTransfer] = []
    private(set) var active: Set<UUID> = []
    private(set) var failed = false
    var loading: Bool { !pending.isEmpty || !active.isEmpty }

    init(_ requests: [YearInReviewImageTransfer] = []) {
        pending = requests
    }

    mutating func next(excluding people: Set<Int>) -> YearInReviewImageTransfer? {
        // A cancelled, slow request still holds its slot and person ID.
        // Unrelated work can use the second slot in the meantime.
        guard let index = pending.firstIndex(where: { item in
            guard let personID = item.personID else { return true }
            return !people.contains(personID)
        }) else { return nil }
        let request = pending.remove(at: index)
        active.insert(request.id)
        return request
    }

    mutating func finish(_ id: UUID, success: Bool) -> Bool {
        guard active.remove(id) != nil else { return false }
        if !success { failed = true }
        return true
    }
}
