#if targetEnvironment(simulator)
import Foundation
@testable import filmfreaks

/// Input states and final file permissions are different spaces. Bit 0 grants
/// names, bit 1 comments, bit 2 locations. The table uses no app validators.
enum CollectionExportMatrix {
    static let inputs: [Input] = {
        var result: [Input] = []
        for list in CollectionExportMovies.allCases {
            for scope in CollectionExportRatings.allCases {
                for decision in CollectionExportBacklogDecision.allCases {
                    for mask in 0..<8 {
                        result.append(Input(list: list, scope: scope, decision: decision, mask: mask))
                    }
                }
            }
        }
        return result
    }()

    struct Input {
        let list: CollectionExportMovies
        let scope: CollectionExportRatings
        let decision: CollectionExportBacklogDecision
        let mask: Int

        var options: CollectionExportOptions {
            CollectionExportOptions(
                movies: list, ratings: scope, backlogDecision: decision,
                reviewerNames: mask & 1 != 0, comments: mask & 2 != 0, locations: mask & 4 != 0
            )
        }

        func form(_ format: CollectionExportFormat) -> CollectionExportForm {
            var form = CollectionExportForm(options: CollectionExportOptions(), format: .json, canChooseMine: true)
            form.apply(.movies(list))
            form.apply(.ratings(scope))
            form.apply(.backlog(decision))
            if mask & 1 != 0 { form.apply(.names) }
            if mask & 2 != 0 { form.apply(.comments) }
            if mask & 4 != 0 { form.apply(.locations) }
            form.apply(.format(format))
            return form
        }
    }

    /// The two explicit decision values enumerate a wire Bool. Use the actual
    /// control state (undecided where inapplicable) to construct a legal request.
    static let selections: [CollectionExportSelection] = inputs.filter { $0.decision != .undecided }.map { input in
        CollectionExportSelection(
            movies: input.list, ratings: input.scope, backlogRatings: input.decision == .include,
            reviewerNames: input.mask & 1 != 0, comments: input.mask & 2 != 0, locations: input.mask & 4 != 0
        )
    }

    static func permits(_ grant: CollectionExportSelection) -> Bool {
        switch (grant.movies, grant.ratings, grant.backlogRatings) {
        case (.watched, .none, false), (.both, .none, false):
            return !grant.reviewerNames && !grant.comments
        case (.backlog, .none, false):
            return !grant.reviewerNames && !grant.comments && !grant.locations
        case (.watched, .mine, false), (.watched, .all, false),
             (.both, .mine, _), (.both, .all, _):
            return true
        case (.backlog, .mine, true), (.backlog, .all, true):
            return !grant.locations
        default:
            return false
        }
    }

    static func request(_ grant: CollectionExportSelection) -> CollectionExportOptions {
        let needsDecision = grant.movies != .watched && grant.ratings != .none
        let choice: CollectionExportBacklogDecision = grant.backlogRatings ? .include : .exclude
        return CollectionExportOptions(
            movies: grant.movies, ratings: grant.ratings,
            backlogDecision: needsDecision ? choice : .undecided,
            reviewerNames: grant.reviewerNames, comments: grant.comments, locations: grant.locations
        )
    }
}
#endif
