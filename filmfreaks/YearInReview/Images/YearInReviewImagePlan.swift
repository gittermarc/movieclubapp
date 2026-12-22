import Foundation

/// Two different local films stay distinct even if they share a public artwork key.
nonisolated struct YearInReviewImageRequest: Hashable, Sendable {
    let filmID: UUID
    let spec: YearInReviewImageSpec
    let role: YearInReviewCreditRole?
    let otherFilmIDs: [UUID]

    init(filmID: UUID, spec: YearInReviewImageSpec,
         role: YearInReviewCreditRole? = nil, otherFilmIDs: [UUID] = []) {
        self.filmID = filmID
        self.spec = spec
        self.role = role
        // A portrait can consult three of its own films. Order comes from
        // the personal projection, not from response order or cached bytes.
        var ids: [UUID] = []
        if role != nil {
            for id in otherFilmIDs.prefix(2) where id != filmID && !ids.contains(id) {
                ids.append(id)
            }
        }
        self.otherFilmIDs = ids
    }

    var filmIDs: [UUID] { [filmID] + otherFilmIDs }

    var personID: Int? {
        guard case .portrait(let id) = spec.kind else { return nil }
        return id
    }
}

nonisolated struct YearInReviewImageScene: Equatable, Sendable {
    typealias Request = YearInReviewImageRequest
    let requests: [Request]
    let month: Int?
    let distinguishPosters: Bool

    /// Three portraits plus three posters also cover the five-poster opening.
    init(_ requests: [Request], month: Int? = nil, distinguishPosters: Bool = false) {
        self.requests = Array(requests.prefix(distinguishPosters ? 3 : 6))
        self.month = month
        self.distinguishPosters = distinguishPosters
    }

    /// Only bounded set lookups here. No traversal of a year or of the library.
    func admitted(in index: YearInReviewIndex, context: YearInReviewImageContext) -> Self {
        let query = YearInReviewImageQuery(
            filmIDs: Set(requests.flatMap(\.filmIDs)), year: context.year,
            perspective: context.perspective, memberID: context.memberID, month: month
        )
        let ids = query.allowed(in: index, checkpoint: {})
        let admitted = requests.filter { request in
            guard ids.contains(request.filmID) else { return false }
            guard let personID = request.personID else { return request.role == nil }
            guard request.role == nil || context.perspective == .personal else { return false }
            return request.filmIDs.allSatisfy { id in
                ids.contains(id) && index.films[id]?.hasCredit(personID, role: request.role) == true
            }
        }
        return Self(admitted, month: month, distinguishPosters: distinguishPosters)
    }
}

nonisolated struct YearInReviewImagePlan: Equatable, Sendable {
    nonisolated enum Position { case current, next }
    let current: YearInReviewImageScene
    let next: YearInReviewImageScene

    init(current: YearInReviewImageScene, next: YearInReviewImageScene = .init([])) {
        self.current = current
        self.next = next
    }

    func contains(_ request: YearInReviewImageRequest, in position: Position) -> Bool {
        (position == .current ? current : next).requests.contains(request)
    }
}

/// Admission and scene navigation are separate from bitmap identity.
nonisolated struct YearInReviewImageContext: Equatable, Sendable {
    let generation: UUID
    let scope: MovieTasteScope
    let revision: UInt64
    let day: YearInReviewMoment.Day
    let year: Int
    let perspective: YearInReviewPerspective
    let memberID: UUID?
    let profileActivation: UUID
    let isolated: Bool
}

nonisolated struct YearInReviewImageAccess: Equatable, Sendable {
    let context: YearInReviewImageContext
    let controlID: UUID
}

nonisolated enum YearInReviewImageState: Sendable {
    case empty, loading, unavailable
    case ready(PreparedImageBitmap)
}
