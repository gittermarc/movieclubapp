/// A request belongs to one sheet and its original film. Finishing the
/// metadata load controls the section, independently of automatic scrolling.
nonisolated struct SearchResultRecommendationFocus {
    let target: Int?
    private(set) var hasLoaded = false
    private var pending: Bool

    init(target: Int? = nil) {
        self.target = target
        pending = target != nil
    }

    mutating func finishLoading(for movieID: Int) {
        guard target == movieID else { return }
        hasLoaded = true
    }

    func canReveal(hasMatches: Bool, revalidating: Bool) -> Bool {
        hasLoaded && (hasMatches || !revalidating)
    }

    mutating func cancelScroll() {
        pending = false
    }

    mutating func consume(for movieID: Int, isCurrent: Bool) -> Bool {
        guard target == movieID, hasLoaded, pending else { return false }
        pending = false
        return isCurrent
    }
}
