import Foundation
import Testing
@testable import filmfreaks

struct ContentMovieSortRulesTests {
    @Test func choicesAndNormalizationAreSpecificToTheActiveList() {
        #expect(MovieSortOption.options(for: .watched) == [
            .dateNewest, .dateOldest, .ratingHigh, .ratingLow, .titleAZ, .titleZA
        ])
        #expect(MovieSortOption.options(for: .backlog) == [
            .addedNewest, .addedOldest, .yearNewest, .yearOldest,
            .ratingHigh, .ratingLow, .titleAZ, .titleZA
        ])
        #expect(MovieSortOption.dateNewest.normalized(for: .backlog) == .addedNewest)
        #expect(MovieSortOption.dateOldest.normalized(for: .backlog) == .addedOldest)
        #expect(MovieSortOption.addedOldest.normalized(for: .watched) == .dateOldest)
        #expect(MovieSortOption.yearNewest.normalized(for: .watched) == .dateNewest)
    }

    @Test func watchedDatesKeepMissingValuesLastInBothDirections() {
        let movies = [
            makeMovie(title: "Missing"),
            makeMovie(title: "New", watchedDate: Date(timeIntervalSince1970: 20)),
            makeMovie(title: "Old", watchedDate: Date(timeIntervalSince1970: 10))
        ]
        #expect(titles(movies, mode: .watched, sort: .dateNewest) == ["New", "Old", "Missing"])
        #expect(titles(movies, mode: .watched, sort: .dateOldest) == ["Old", "New", "Missing"])
    }

    @Test func backlogUsesAddedAtWithoutInventingDatesFromReleaseYears() {
        let movies = [
            makeMovie(title: "Legacy", year: "2099"),
            makeMovie(title: "New", year: "1990", addedAt: Date(timeIntervalSince1970: 20)),
            makeMovie(title: "Old", year: "2026", addedAt: Date(timeIntervalSince1970: 10))
        ]
        #expect(titles(movies, sort: .addedNewest) == ["New", "Old", "Legacy"])
        #expect(titles(movies, sort: .addedOldest) == ["Old", "New", "Legacy"])
        #expect(movies.first?.addedAt == nil)
    }

    @Test func releaseYearsAreNumericAndInvalidYearsStayLastInBothDirections() {
        let movies = [
            makeMovie(title: "No Year", year: ""),
            makeMovie(title: "Nine", year: "9"),
            makeMovie(title: "Ten", year: " 10 "),
            makeMovie(title: "Modern", year: "2026"),
            makeMovie(title: "Invalid", year: "2020–2024"),
            makeMovie(title: "Zero", year: "0")
        ]
        #expect(titles(movies, sort: .yearNewest) == [
            "Modern", "Ten", "Nine", "Invalid", "No Year", "Zero"
        ])
        #expect(titles(movies, sort: .yearOldest) == [
            "Nine", "Ten", "Modern", "Invalid", "No Year", "Zero"
        ])
    }

    @Test func equalPrimaryValuesAlwaysUseTitleThenStableId() {
        let first = UUID(uuidString: "11111111-1111-1111-1111-111111111111")!
        let second = UUID(uuidString: "22222222-2222-2222-2222-222222222222")!
        let third = UUID(uuidString: "33333333-3333-3333-3333-333333333333")!
        let date = Date(timeIntervalSince1970: 10)
        let movies = [
            makeMovie(id: third, title: "Beta", watchedDate: date, addedAt: date),
            makeMovie(id: second, title: "Alpha", watchedDate: date, addedAt: date),
            makeMovie(id: first, title: "Alpha", watchedDate: date, addedAt: date)
        ]
        for mode in MovieListMode.allCases {
            for sort in MovieSortOption.options(for: mode) {
                let sorted = ordered(movies, mode: mode, sort: sort)
                let alphas = sorted.filter { $0.title == "Alpha" }
                #expect(alphas.map(\.id) == [first, second])
                #expect(sorted.map(\.title) == (sort == .titleZA ?
                    ["Beta", "Alpha", "Alpha"] : ["Alpha", "Alpha", "Beta"]))
            }
        }
    }

    @Test func ratingSortHonorsTheConfiguredModeAndFallback() {
        let movies = [
            makeMovie(title: "Criteria", ratings: [Rating(
                reviewerName: "A", scores: [.action: 3], fazitScore: 2
            )]),
            makeMovie(title: "Verdict", ratings: [Rating(
                reviewerName: "A", scores: [.action: 1], fazitScore: 9
            )]),
            makeMovie(title: "TMDb", tmdbRating: 9.5),
            makeMovie(title: "Text", ratings: [Rating(
                reviewerName: "A", scores: [:], comment: "Text"
            )])
        ]
        #expect(ordered(movies, mode: .watched, sort: .ratingHigh).map(\.title) == [
            "Criteria", "Verdict", "Text", "TMDb"
        ])
        #expect(ordered(movies, mode: .backlog, sort: .ratingHigh,
                        ratingMode: .fazitAverage).map(\.title) == [
            "Verdict", "Criteria", "Text", "TMDb"
        ])
        #expect(ordered(movies, mode: .backlog, sort: .ratingHigh,
                        ratingMode: .fazitAverage, includesTMDb: true).map(\.title) == [
            "TMDb", "Verdict", "Criteria", "Text"
        ])
        #expect(ordered(movies, mode: .backlog, sort: .ratingLow,
                        ratingMode: .fazitAverage, includesTMDb: true).map(\.title) == [
            "Criteria", "Verdict", "TMDb", "Text"
        ])
    }

    private func titles(
        _ movies: [Movie], mode: MovieListMode = .backlog, sort: MovieSortOption
    ) -> [String] {
        ordered(movies, mode: mode, sort: sort).map(\.title)
    }

    private func ordered(
        _ movies: [Movie], mode: MovieListMode, sort: MovieSortOption,
        ratingMode: RatingDisplayMode = .ratingAverage, includesTMDb: Bool = false
    ) -> [Movie] {
        movies.sorted {
            ContentMovieSortRules.isOrderedBefore(
                $0, $1, mode: mode, sort: sort, ratingDisplayMode: ratingMode,
                showTMDbRatingsInLists: includesTMDb
            )
        }
    }

    private func makeMovie(
        id: UUID = UUID(), title: String, year: String = "2026",
        tmdbRating: Double? = nil, ratings: [Rating] = [],
        watchedDate: Date? = nil, addedAt: Date? = nil
    ) -> Movie {
        Movie(id: id, title: title, year: year, tmdbRating: tmdbRating, ratings: ratings,
              watchedDate: watchedDate, addedAt: addedAt)
    }
}
