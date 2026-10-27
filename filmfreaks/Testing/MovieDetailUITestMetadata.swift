#if DEBUG
import Foundation

/// Every endpoint is supplied explicitly. Missing images are intentional: this
/// fixture never depends on an image server, TMDb key or the live metadata cache.
nonisolated enum MovieDetailUITestMetadata {
    static let movieID = 910_001
    static let searchID = 910_002
    static let longTitle = "Die außergewöhnlich lange Reise durch eine Stadt voller vergessener Filmgeschichten und unerwarteter Begegnungen"

    @MainActor static var title: String {
        RatingDraftUITestConfiguration.usesLongMovieTitle ? longTitle : "Filmgeschichten"
    }

    @MainActor static func details(id: Int) -> TMDbMovieDetails {
        makeDetails(id: id, title: title, isMissing: RatingDraftUITestConfiguration.usesMissingMetadata)
    }

    static func makeDetails(id: Int, title: String, isMissing: Bool) -> TMDbMovieDetails {
        guard !isMissing else {
            return TMDbMovieDetails(id: id, title: title, vote_average: 0)
        }
        return TMDbMovieDetails(
            id: id, title: title,
            tagline: "Jede Begegnung hinterlässt eine Geschichte.",
            overview: String(repeating: "Eine Filmrestauratorin entdeckt verborgene Geschichten ihrer Stadt. ", count: 18)
                + "Das Ende der ausführlichen Handlung.",
            release_date: id == searchID ? "2027-10-17" : "2026-10-17",
            original_title: "Stories of a City", original_language: "en",
            runtime: 123, vote_average: 7.8,
            credits: TMDbCredits(
                cast: [
                    TMDbCast(id: 910_100, name: "Erste Testperson", popularity: nil, character: "Die Restauratorin", profile_path: nil),
                    TMDbCast(id: 910_101, name: "Zweite Testperson", popularity: nil, character: "Der Nachbar", profile_path: nil)
                ],
                crew: [TMDbCrew(id: 910_102, name: "Testregisseurin", popularity: nil, job: "Director")]
            ),
            keywords: TMDbKeywordsResponse(keywords: [TMDbKeyword(id: 1, name: "Filmrestaurierung")], results: nil),
            videos: TMDbVideosResponse(results: [TMDbVideo(key: "fixture-trailer", name: "Trailer", site: "YouTube", type: "Trailer")]),
            genres: [TMDbGenre(id: 18, name: "Drama")],
            spoken_languages: [TMDbSpokenLanguage(english_name: "English", iso_639_1: "en", name: "English")],
            status: "Released", budget: 1_000_000, revenue: 2_000_000
        )
    }

    @MainActor static func coordinator(gate: MovieDetailUITestLoadGate) -> MovieMetadataLoadCoordinator {
        let fixtureTitle = title
        let isMissing = RatingDraftUITestConfiguration.usesMissingMetadata
        let shouldFail = RatingDraftUITestConfiguration.usesMetadataFailure
        let shouldHold = RatingDraftUITestConfiguration.holdsMetadataLoad
        let repository = TMDbMetadataRepository(dependencies: .init(
            fetchMovieDetails: { id in
                if shouldHold { await gate.wait() }
                if shouldFail { throw TMDbError.requestFailed }
                return makeDetails(id: id, title: fixtureTitle, isMissing: isMissing)
            },
            fetchMovieWatchProviders: { _, _ in
                guard !isMissing else { return nil }
                return TMDbWatchProvidersCountry(
                    link: "https://example.invalid/streaming",
                    flatrate: [TMDbWatchProvider(provider_id: 910, provider_name: "Teststream", logo_path: nil, display_priority: 1)],
                    ads: nil, free: nil, rent: nil, buy: nil
                )
            }
        ))
        return MovieMetadataLoadCoordinator(dependencies: .init(repository: repository, ingestPopularityFromCredits: { _, _ in }))
    }
}

actor MovieDetailUITestLoadGate {
    private var isReleased = false
    private var continuations: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        guard !isReleased else { return }
        await withCheckedContinuation { continuations.append($0) }
    }

    func release() {
        isReleased = true
        let waiting = continuations
        continuations.removeAll()
        for continuation in waiting { continuation.resume() }
    }
}
#endif
