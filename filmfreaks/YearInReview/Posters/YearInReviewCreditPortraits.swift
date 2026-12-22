import CoreGraphics
import Foundation

nonisolated extension YearInReviewCreditPage {
    /// The central circle has twice the width of one cover. Use the same
    /// pixel budget for all selectable faces, since each can take the centre.
    func portraitRequests(for poster: YearInReviewImageSpec) -> [YearInReviewImageRequest] {
        guard poster.kind == .poster else { return [] }
        let pixels = CGFloat(poster.target.width) * 2
        let square = CGSize(width: pixels, height: pixels)
        return people.compactMap { person in
            guard let ids = portraitFilms[person.id], let first = ids.first,
                  let spec = YearInReviewImageSpec(kind: .portrait(personID: person.id),
                                                   pointSize: square, displayScale: 1) else { return nil }
            return YearInReviewImageRequest(filmID: first, spec: spec, role: role,
                                            otherFilmIDs: Array(ids.dropFirst()))
        }
    }
}
