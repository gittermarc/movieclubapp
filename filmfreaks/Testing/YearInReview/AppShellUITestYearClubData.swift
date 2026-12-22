#if DEBUG && targetEnvironment(simulator)
import Foundation

/// Change only the isolated launch copies. Every variant still passes through
/// the same rating, date, genre and comparison jobs as the September history.
@MainActor
enum AppShellUITestYearClubData {
    private typealias History = AppShellUITestYearInReview
    private enum Sample: String, CaseIterable {
        case single, tied, overlap, rounded, titles, covers, unanimous, onlyGrade
        case credits, creditsAccessible, creditsHold
    }

    static var accessible: Bool { flag("accessible") || (usesCredits && sample == .creditsAccessible) }
    static var holdResponse: Bool { flag("hold") }

    static var usesCredits: Bool {
        guard !AppShellUITestConfiguration.holdsYearInReviewPeople else { return false }
        let flags = ProcessInfo.processInfo.arguments
        guard flags.contains("-shell-ui-year-posters") != flags.contains("-shell-ui-year-missing") else {
            return false
        }
        switch sample {
        case .credits, .creditsAccessible, .creditsHold: return true
        default: return false
        }
    }

    static var holdsPortrait: Bool { usesCredits && sample == .creditsHold }

    private static func flag(_ name: String) -> Bool {
        AppShellUITestConfiguration.usesYearInReview
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-year-club-" + name)
    }

    private static var sample: Sample? {
        let matches = Sample.allCases.filter { flag($0.rawValue) }
        return matches.count == 1 ? matches.first : nil
    }

    static func usesBridgeArtwork(_ id: UUID) -> Bool {
        sample == .covers && id == History.id(13)
    }

    static func movies(_ input: [Movie]) -> [Movie] {
        guard let sample else { return input }
        switch sample {
        case .credits, .creditsAccessible, .creditsHold:
            return usesCredits ? input.map { ShellYearPortrait.addCredits(to: $0) } : input
        default:
            break
        }
        let current = [History.id(11), History.id(12), History.id(13), History.id(14), History.id(15)]
        return input.compactMap { original in
            guard let index = current.firstIndex(of: original.id) else { return nil }
            var film = original
            let first = UInt8(80 + index * 3)
            switch sample {
            case .single:
                // One dated film, no numbers and no known genre.
                guard original.id == History.id(15) else { return nil }
                film.genreIds = [999_999]
            case .onlyGrade:
                // Nebel keeps its newer text and contributes no number. Hafen
                // still has a comparison basis, but is the only own grade.
                guard original.id == History.id(12) || original.id == History.id(14) else { return nil }
            case .tied:
                film.genreIds = [[12], [16], [18], [28], [53]][index]
                film.ratings = [History.row(first, History.a, 6), History.row(first + 1, History.b, 10)]
            case .overlap:
                // Both genres have three films. Two of those films belong to both.
                film.genreIds = [[18, 53], [18, 53], [18], [53], [999_999]][index]
                if original.id == History.id(13) {
                    film.ratings = [History.row(first, History.a, 8), History.row(first + 1, History.b, 9),
                                    History.row(first + 2, History.c, 10)]
                }
            case .rounded:
                guard index < 2 else { return nil }
                film.genreIds = [999_999]
                film.ratings = closeRatings(first, lower: index == 0)
            case .titles:
                if original.id == History.id(13) { film.title = "Brücke" }
            case .covers, .credits, .creditsAccessible, .creditsHold:
                break
            case .unanimous:
                film.genreIds = [999_999]
                film.ratings = [History.row(first, History.a, 8), History.row(first + 1, History.b, 8)]
            }
            return film
        }
    }

    /// Both means round to 6.9 at one decimal. The spread leader is Brücke,
    /// but the higher criteria-only film rating belongs to Hafen.
    private static func closeRatings(_ key: UInt8, lower: Bool) -> [Rating] {
        var criteria: [RatingCriterion: Int] = [
            .music: 2, .action: 1, .humor: 1, .emotion: 1, .suspense: 1, .ambition: 1
        ]
        if lower { criteria[.erotic] = 1 }
        return [
            History.row(key, History.a, nil, criteria: [.music: 3]),
            History.row(key + 1, History.b, nil, criteria: criteria)
        ]
    }
}
#endif
