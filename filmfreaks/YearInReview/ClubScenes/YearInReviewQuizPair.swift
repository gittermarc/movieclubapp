import Foundation

/// The output contains two local films or none. Artwork keys never leave the
/// background selection. Lack of a poster still permits a distinct title card.
nonisolated enum YearInReviewQuizPair {
    private typealias Poster = YearInReviewPosterFilm
    private typealias Art = YearInReviewQuizArtwork

    static func select(
        for winner: YearInReviewPosterFilm, candidates: [YearInReviewPosterFilm],
        source: YearInReviewSource, checkpoint: () throws -> Void
    ) rethrows -> [YearInReviewPosterFilm] {
        guard let solution = spokenTitle(winner.title) else { return [] }
        var groups: [String: [Poster]] = [:]
        var order: [String] = []
        var ids: Set<UUID> = [winner.id]
        for candidate in candidates {
            try checkpoint()
            guard let title = spokenTitle(candidate.title), title != solution,
                  ids.insert(candidate.id).inserted else { continue }
            if groups[title] == nil { order.append(title) }
            groups[title, default: []].append(candidate)
        }
        guard order.count >= 2 else { return [] }
        let artwork = try source.quizArtwork(for: ids, checkpoint: checkpoint)
        guard let answer = artwork[winner.id] else { return [] }
        var earlier: [(Poster, Art)] = []
        var matches = Matches()
        for title in order {
            var group: [(Poster, Art)] = []
            for candidate in groups[title, default: []] {
                try checkpoint()
                guard let art = artwork[candidate.id], !art.conflicts(with: answer) else { continue }
                if matches.count(for: art) < earlier.count {
                    // A compatible earlier row exists. Scan just once, and
                    // verify the chosen pair with the source's actual rule.
                    for (first, other) in earlier {
                        try checkpoint()
                        if !other.conflicts(with: art) { return [first, candidate] }
                    }
                }
                group.append((candidate, art))
            }
            // Commit a whole title at once so it can never match itself.
            for (film, art) in group {
                try checkpoint()
                matches.record(art)
                earlier.append((film, art))
            }
        }
        return []
    }

    /// Ignore differences that need not be spoken. Keep the original label
    /// on the actual film, including its punctuation and spelling.
    private static func spokenTitle(_ title: String) -> String? {
        let folded = title.folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive],
                                   locale: Locale(identifier: "de_DE"))
        let letters = folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        let key = String(String.UnicodeScalarView(letters))
        return key.isEmpty || key == "filmohnetitel" ? nil : key
    }

    /// Count the union of matching movie IDs and matching paths without
    /// comparing all pairs in a large year full of duplicate artwork.
    private nonisolated struct Matches {
        private var paths: [String: Int] = [:]
        private var movies: [Int: Int] = [:]
        private var both: [Int: [String: Int]] = [:]

        mutating func record(_ art: Art) {
            if let path = art.posterPath { paths[path, default: 0] += 1 }
            if let id = art.tmdbID {
                movies[id, default: 0] += 1
                if let path = art.posterPath { both[id, default: [:]][path, default: 0] += 1 }
            }
        }

        func count(for art: Art) -> Int {
            var total = 0
            if let path = art.posterPath { total += paths[path, default: 0] }
            if let id = art.tmdbID {
                total += movies[id, default: 0]
                if let path = art.posterPath { total -= both[id]?[path] ?? 0 }
            }
            return total
        }
    }
}
