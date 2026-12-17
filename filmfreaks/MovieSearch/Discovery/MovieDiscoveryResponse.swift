import Foundation

/// Page numbers are fixed to 1. Positions start at 1 before filtering or deduplication.
nonisolated struct MovieDiscoveryOrigin: Codable, Hashable, Sendable {
    nonisolated enum Source: String, Codable, Sendable {
        case recommendations, similar
    }

    let movieID: Int
    let seedID: Int
    let source: Source
    let position: Int
}

/// Public fields from a second presentation of the same TMDb film.
/// Only used for exclusion by title and year. Never an extra origin.
nonisolated struct MovieDiscoveryTitleVariant: Codable, Hashable, Sendable {
    let movieID: Int
    let title: String
    let releaseDate: String?

    var key: String { MovieSearchMapper.key(title: title, releaseDate: releaseDate) }

    fileprivate static func distinct(_ variants: [Self]?, in results: [TMDbMovieResult]) -> [Self]? {
        guard let variants, !variants.isEmpty,
              variants.count <= MovieDiscoveryResponse.recommendationBudget - results.count else { return nil }
        var keys: [Int: Set<String>] = [:]
        for result in results where result.isValidDiscoveryCandidate {
            keys[result.id, default: []].insert(MovieSearchMapper.key(for: result))
        }
        let unique = variants.filter { variant in
            guard !variant.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
            return keys[variant.movieID]?.insert(variant.key).inserted == true
        }
        return unique.isEmpty ? nil : unique
    }
}

/// Public TMDb data only. Older payloads may contain a local title. Neither
/// CodingKeys nor the stored properties include it, even on a decode/encode round trip.
nonisolated struct MovieDiscoveryResponse: Codable, Equatable, Sendable {
    static let recommendationBudget = 80

    let kind: MovieDiscoveryShelfKind
    let results: [TMDbMovieResult]
    let generatedAt: Date
    let seedIDs: [Int]?
    let origins: [MovieDiscoveryOrigin]?
    let titleVariants: [MovieDiscoveryTitleVariant]?

    init(kind: MovieDiscoveryShelfKind, results: [TMDbMovieResult],
         seedTitle _: String? = nil, generatedAt: Date,
         seedIDs: [Int]? = nil, origins: [MovieDiscoveryOrigin]? = nil,
         titleVariants: [MovieDiscoveryTitleVariant]? = nil) {
        self.kind = kind
        self.results = results
        self.generatedAt = generatedAt
        self.seedIDs = seedIDs
        self.origins = origins
        self.titleVariants = kind == .personalizedRecommendations
            ? MovieDiscoveryTitleVariant.distinct(titleVariants, in: results) : nil
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        self.init(kind: try fields.decode(MovieDiscoveryShelfKind.self, forKey: .kind),
                  results: try fields.decode([TMDbMovieResult].self, forKey: .results),
                  generatedAt: try fields.decode(Date.self, forKey: .generatedAt),
                  seedIDs: try? fields.decode([Int].self, forKey: .seedIDs),
                  origins: try? fields.decode([MovieDiscoveryOrigin].self, forKey: .origins),
                  titleVariants: try? fields.decode([MovieDiscoveryTitleVariant].self, forKey: .titleVariants))
    }

    /// The cache key alone cannot vouch for a payload. Discard inconsistent
    /// attribution as a unit while keeping readable legacy cards available.
    func validated(for plan: [Int]) -> Self {
        guard kind == .personalizedRecommendations, seedIDs == plan,
              !plan.isEmpty, plan.count <= 3, plan.allSatisfy({ $0 > 0 }),
              Set(plan).count == plan.count, let origins,
              let best = checkedOrigins(origins, plan: plan) else {
            // A public title can still exclude a known film without
            // establishing any relationship to a particular seed.
            return Self(kind: kind, results: results, generatedAt: generatedAt,
                        titleVariants: titleVariants)
        }
        return Self(kind: kind, results: results, generatedAt: generatedAt,
                    seedIDs: plan, origins: best, titleVariants: titleVariants)
    }

    private func checkedOrigins(_ evidence: [MovieDiscoveryOrigin], plan: [Int]) -> [MovieDiscoveryOrigin]? {
        let budget = Self.recommendationBudget
        guard let source = evidence.first?.source, evidence.count <= budget,
              !results.isEmpty, results.count <= budget else { return nil }
        let candidates = Set(results.map(\.id))
        guard candidates.count == results.count,
              results.allSatisfy({ $0.isValidDiscoveryCandidate }) else { return nil }

        var slots: [Int: [Int: Int]] = [:]
        for origin in evidence {
            let seed = origin.seedID
            let id = origin.movieID
            let position = origin.position
            guard origin.source == source, plan.contains(seed),
                  source != .similar || seed == plan.first,
                  candidates.contains(id), seed != id,
                  position > 0, position <= budget else { return nil }
            if let other = slots[seed]?[position], other != id { return nil }
            slots[seed, default: [:]][position] = id
        }
        let requiredCount = slots.values.reduce(0) { $0 + ($1.keys.max() ?? 0) }
        guard requiredCount <= budget else { return nil }

        // Replay only public slots. The first occurrence of each film must
        // reproduce the saved candidate order, even after a JSON round trip.
        var best: [MovieDiscoveryOrigin] = []
        var seen = Set<Int>()
        var order: [Int] = []
        for seed in plan {
            guard let page = slots[seed] else { continue }
            var onPage = Set<Int>()
            for position in page.keys.sorted() {
                guard let id = page[position], onPage.insert(id).inserted else { continue }
                if seen.insert(id).inserted { order.append(id) }
                best.append(MovieDiscoveryOrigin(movieID: id, seedID: seed, source: source, position: position))
            }
        }
        guard order == results.map(\.id) else { return nil }
        return best
    }
}
