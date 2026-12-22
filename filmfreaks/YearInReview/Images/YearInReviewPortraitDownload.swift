import Foundation

/// One authorized person, never a name search. The details lookup and image
/// load are sequential, within the same slot of the opening's existing queue.
nonisolated struct YearInReviewPortraitDownload: Sendable {
    typealias Request = YearInReviewImageRequest
    let id = UUID()
    let personID: Int
    let knownPath: String?
    let spec: YearInReviewImageSpec
    let receivers: [Request]

    static func offers(
        in scene: YearInReviewImageScene, missing: [Request: YearInReviewPortraitSource],
        canQueryPeople: Bool
    ) -> [Self] {
        var order: [Int] = []
        var groups: [Int: [Request]] = [:]
        let roles = Set(scene.requests.compactMap(\.role))
        guard roles.count == 1, !scene.distinguishPosters else { return [] }
        for request in scene.requests {
            guard request.role != nil, let person = request.personID, person > 0 else { continue }
            if groups[person] == nil { order.append(person) }
            groups[person, default: []].append(request)
        }
        // The limit counts visible people, regardless of local hits.
        return order.prefix(3).compactMap { person in
            let rows = groups[person, default: []].filter { missing[$0]?.id == person }
            guard let largest = rows.max(by: { $0.spec.target.width < $1.spec.target.width }) else { return nil }
            let paths = rows.compactMap { YearInReviewImagePath.checked(missing[$0]?.path) }
            guard !paths.isEmpty || canQueryPeople else { return nil }
            return Self(personID: person, knownPath: paths.first, spec: largest.spec, receivers: rows)
        }
    }

    @MainActor
    func fetch(using client: YearInReviewImageClient, scope: PosterImageScope) async -> YearInReviewImageLookup? {
        guard !Task.isCancelled, scope.isCurrent(),
              case .portrait(let expectedID) = spec.kind, expectedID == personID else { return nil }
        let path: String?
        if let knownPath {
            path = knownPath
        } else {
            path = try? await client.profilePath(for: personID)
        }
        guard !Task.isCancelled, scope.isCurrent(), let path else { return nil }
        let bitmap = try? await client.portrait(path: path, spec: spec)
        guard !Task.isCancelled, scope.isCurrent() else { return nil }
        // If only the image failed, the next deliberate retry on this page
        // does not need to transmit the same person ID a second time.
        return YearInReviewImageLookup(bitmap, portrait: YearInReviewPortraitSource(id: personID, path: path))
    }
}

nonisolated enum YearInReviewImageTransfer: Sendable {
    case poster(YearInReviewPosterDownload)
    case portrait(YearInReviewPortraitDownload)

    var id: UUID {
        switch self {
        case .poster(let item): item.id
        case .portrait(let item): item.id
        }
    }

    var receivers: [YearInReviewImageRequest] {
        switch self {
        case .poster(let item): item.receivers
        case .portrait(let item): item.receivers
        }
    }

    var personID: Int? {
        guard case .portrait(let item) = self else { return nil }
        return item.personID
    }

    @MainActor
    func fetch(using client: YearInReviewImageClient, scope: PosterImageScope) async -> YearInReviewImageLookup? {
        switch self {
        case .poster(let item):
            guard !Task.isCancelled, scope.isCurrent() else { return nil }
            let bitmap = try? await client.download(item)
            return YearInReviewImageLookup(bitmap)
        case .portrait(let item):
            return await item.fetch(using: client, scope: scope)
        }
    }
}
