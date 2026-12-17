//
//  TMDbAPI+Models.swift
//  filmfreaks
//

import Foundation

// MARK: - API Models

nonisolated struct TMDbSearchResponse: Codable, Sendable {
    let page: Int
    let results: [TMDbMovieResult]
    let total_pages: Int
    let total_results: Int
}

nonisolated struct TMDbMovieResult: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let title: String
    let release_date: String?
    let vote_average: Double
    let poster_path: String?
    let backdrop_path: String?
    let genre_ids: [Int]?

    init(
        id: Int,
        title: String,
        release_date: String?,
        vote_average: Double,
        poster_path: String?,
        backdrop_path: String? = nil,
        genre_ids: [Int]? = nil
    ) {
        self.id = id
        self.title = title
        self.release_date = release_date
        self.vote_average = vote_average
        self.poster_path = poster_path
        self.backdrop_path = backdrop_path
        self.genre_ids = genre_ids
    }

    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try fields.decode(Int.self, forKey: .id),
            title: try fields.decode(String.self, forKey: .title),
            release_date: try fields.decodeIfPresent(String.self, forKey: .release_date),
            vote_average: try fields.decode(Double.self, forKey: .vote_average),
            poster_path: try fields.decodeIfPresent(String.self, forKey: .poster_path),
            backdrop_path: try fields.decodeIfPresent(String.self, forKey: .backdrop_path),
            genre_ids: try? fields.decode([Int].self, forKey: .genre_ids)
        )
    }
}

nonisolated struct TMDbCredits: Codable, Sendable {
    let cast: [TMDbCast]
    let crew: [TMDbCrew]
}

nonisolated struct TMDbCast: Codable, Sendable {
    /// ✅ TMDb Person ID (wichtig für Persistenz & eindeutige Zuordnung)
    let id: Int
    let name: String
    /// Popularity wird in Credits/Details Responses typischerweise mitgeliefert.
    /// Optional & backwards-compatible (wenn ein Endpoint es nicht sendet).
    let popularity: Double?
    let character: String?
    /// Optionales Profilbild (kommt aus /credits; kann nil sein)
    let profile_path: String?
}

nonisolated struct TMDbCrew: Codable, Sendable {
    /// ✅ TMDb Person ID (für Director-Goals)
    let id: Int
    let name: String
    /// Popularity wird in Credits/Details Responses typischerweise mitgeliefert.
    /// Optional & backwards-compatible (wenn ein Endpoint es nicht sendet).
    let popularity: Double?
    let job: String?
}

nonisolated struct TMDbKeyword: Codable, Sendable {
    let id: Int
    let name: String
}

nonisolated struct TMDbKeywordsResponse: Codable, Sendable {
    /// Je nach Endpoint liefert TMDb entweder `keywords` oder `results`
    let keywords: [TMDbKeyword]?
    let results: [TMDbKeyword]?

    nonisolated var allKeywords: [TMDbKeyword] {
        (keywords ?? []) + (results ?? [])
    }
}

nonisolated struct TMDbVideo: Codable, Sendable {
    let key: String
    let name: String
    let site: String
    let type: String
}

nonisolated struct TMDbVideosResponse: Codable, Sendable {
    let results: [TMDbVideo]
}

nonisolated struct TMDbGenre: Codable, Hashable, Identifiable, Sendable {
    let id: Int
    let name: String
}

nonisolated struct TMDbGenreListResponse: Decodable, Sendable {
    let genres: [TMDbGenre]
}

nonisolated struct TMDbCollectionSummary: Codable, Equatable, Sendable {
    let id: Int
    let name: String
    let poster_path: String?
    let backdrop_path: String?
}

nonisolated struct TMDbCollectionDetails: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let name: String
    let overview: String?
    let poster_path: String?
    let backdrop_path: String?
    let parts: [TMDbCollectionPart]

    init(
        id: Int,
        name: String,
        overview: String? = nil,
        poster_path: String? = nil,
        backdrop_path: String? = nil,
        parts: [TMDbCollectionPart]
    ) {
        self.id = id
        self.name = name
        self.overview = overview
        self.poster_path = poster_path
        self.backdrop_path = backdrop_path
        self.parts = parts
    }
}

nonisolated struct TMDbCollectionPart: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let title: String
    let release_date: String?
    let poster_path: String?
    let backdrop_path: String?
    let vote_average: Double

    init(
        id: Int,
        title: String,
        release_date: String? = nil,
        poster_path: String? = nil,
        backdrop_path: String? = nil,
        vote_average: Double = 0
    ) {
        self.id = id
        self.title = title
        self.release_date = release_date
        self.poster_path = poster_path
        self.backdrop_path = backdrop_path
        self.vote_average = vote_average
    }
}

nonisolated struct TMDbImage: Codable, Hashable, Sendable {
    let aspect_ratio: Double?
    let height: Int?
    let iso_639_1: String?
    let file_path: String
    let vote_average: Double?
    let vote_count: Int?
    let width: Int?
}

nonisolated struct TMDbMovieImagesResponse: Codable, Sendable {
    let backdrops: [TMDbImage]
    let logos: [TMDbImage]
    let posters: [TMDbImage]
}

nonisolated struct TMDbReleaseDate: Codable, Sendable {
    let certification: String
    let descriptors: [String]?
    let iso_639_1: String?
    let note: String?
    let release_date: String
    let type: Int
}

nonisolated struct TMDbReleaseDatesCountry: Codable, Sendable {
    let iso_3166_1: String
    let release_dates: [TMDbReleaseDate]
}

nonisolated struct TMDbReleaseDatesResponse: Codable, Sendable {
    let results: [TMDbReleaseDatesCountry]
}

nonisolated struct TMDbExternalIDs: Codable, Sendable {
    let imdb_id: String?
    let wikidata_id: String?
    let facebook_id: String?
    let instagram_id: String?
    let twitter_id: String?
}

nonisolated struct TMDbProductionCompany: Codable, Identifiable, Sendable {
    let id: Int
    let logo_path: String?
    let name: String
    let origin_country: String?
}

nonisolated struct TMDbProductionCountry: Codable, Hashable, Sendable {
    let iso_3166_1: String
    let name: String
}

nonisolated struct TMDbSpokenLanguage: Codable, Hashable, Sendable {
    let english_name: String?
    let iso_639_1: String
    let name: String
}

nonisolated struct TMDbMovieDetails: Codable, Sendable {
    let id: Int
    let title: String

    // ✅ Quick Wins: mehr Details
    let tagline: String?
    let overview: String?
    let release_date: String?
    let original_title: String?
    let original_language: String?

    let runtime: Int?
    let vote_average: Double
    let poster_path: String?
    let backdrop_path: String?
    let belongs_to_collection: TMDbCollectionSummary?

    let budget: Int?
    let revenue: Int?
    let homepage: String?
    let status: String?
    let production_companies: [TMDbProductionCompany]?
    let production_countries: [TMDbProductionCountry]?
    let spoken_languages: [TMDbSpokenLanguage]?

    let credits: TMDbCredits?
    let keywords: TMDbKeywordsResponse?
    let videos: TMDbVideosResponse?
    let images: TMDbMovieImagesResponse?
    let release_dates: TMDbReleaseDatesResponse?
    let external_ids: TMDbExternalIDs?
    let genres: [TMDbGenre]?

    init(
        id: Int,
        title: String,
        tagline: String? = nil,
        overview: String? = nil,
        release_date: String? = nil,
        original_title: String? = nil,
        original_language: String? = nil,
        runtime: Int? = nil,
        vote_average: Double,
        poster_path: String? = nil,
        credits: TMDbCredits? = nil,
        keywords: TMDbKeywordsResponse? = nil,
        videos: TMDbVideosResponse? = nil,
        genres: [TMDbGenre]? = nil,
        backdrop_path: String? = nil,
        belongs_to_collection: TMDbCollectionSummary? = nil,
        images: TMDbMovieImagesResponse? = nil,
        release_dates: TMDbReleaseDatesResponse? = nil,
        external_ids: TMDbExternalIDs? = nil,
        production_companies: [TMDbProductionCompany]? = nil,
        production_countries: [TMDbProductionCountry]? = nil,
        spoken_languages: [TMDbSpokenLanguage]? = nil,
        status: String? = nil,
        homepage: String? = nil,
        budget: Int? = nil,
        revenue: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.tagline = tagline
        self.overview = overview
        self.release_date = release_date
        self.original_title = original_title
        self.original_language = original_language
        self.runtime = runtime
        self.vote_average = vote_average
        self.poster_path = poster_path
        self.backdrop_path = backdrop_path
        self.belongs_to_collection = belongs_to_collection
        self.budget = budget
        self.revenue = revenue
        self.homepage = homepage
        self.status = status
        self.production_companies = production_companies
        self.production_countries = production_countries
        self.spoken_languages = spoken_languages
        self.credits = credits
        self.keywords = keywords
        self.videos = videos
        self.images = images
        self.release_dates = release_dates
        self.external_ids = external_ids
        self.genres = genres
    }
}

// MARK: - Watch Providers

nonisolated struct TMDbWatchProvider: Codable, Identifiable, Hashable, Sendable {
    let provider_id: Int
    let provider_name: String
    let logo_path: String?
    let display_priority: Int?

    nonisolated var id: Int { provider_id }
}

nonisolated struct TMDbWatchProvidersCountry: Codable, Sendable {
    let link: String?

    /// Subscription streaming services ("flatrate" in TMDb)
    let flatrate: [TMDbWatchProvider]?

    /// Ad-supported streaming services
    let ads: [TMDbWatchProvider]?

    /// Free streaming services
    let free: [TMDbWatchProvider]?

    /// Rental offers
    let rent: [TMDbWatchProvider]?

    /// Buy offers
    let buy: [TMDbWatchProvider]?
}

nonisolated struct TMDbWatchProvidersResponse: Codable, Sendable {
    let id: Int
    let results: [String: TMDbWatchProvidersCountry]
}

nonisolated struct TMDbWatchProvidersListResponse: Codable, Sendable {
    let results: [TMDbWatchProvider]
}

// MARK: - Personen

nonisolated struct TMDbPersonSearchResponse: Decodable, Sendable {
    let results: [TMDbPersonSummary]
}

nonisolated struct TMDbPersonSummary: Decodable, Identifiable, Sendable {
    let id: Int
    let name: String
    let profile_path: String?
    let known_for_department: String?
    let popularity: Double?
}

nonisolated struct TMDbPersonDetails: Decodable, Sendable {
    let id: Int
    let name: String
    let biography: String?
    let birthday: String?
    let deathday: String?
    let place_of_birth: String?
    let profile_path: String?
    let homepage: String?
    let known_for_department: String?
    let also_known_as: [String]?
    let popularity: Double?
}

// MARK: - Keyword Search

nonisolated struct TMDbKeywordSearchResponse: Decodable, Sendable {
    let results: [TMDbKeywordSummary]
}

nonisolated struct TMDbKeywordSummary: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
}

// MARK: - Errors

nonisolated enum TMDbError: Error, Sendable {
    case missingAPIKey
    case invalidURL
    case requestFailed
    case decodingFailed
}
