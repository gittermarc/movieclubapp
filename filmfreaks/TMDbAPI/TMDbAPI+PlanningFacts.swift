import Foundation

nonisolated enum MoviePlanningTransportError: Error, Sendable {
    case rateLimited(retryAfter: TimeInterval?)
    case httpStatus(Int)
    case invalidResponse
}

/// Intentionally independent of the broad detailPage/quickAdd request profile.
/// There is no append_to_response, credit/recommendation/collection request, or
/// automatic retry. The planning service owns its separate request budget.
nonisolated extension TMDbAPI {
    func fetchMoviePlanningFacts(id: Int) async throws -> MoviePlanningFacts {
        let url = try makePlanningFactsURL(id: id)
        let response: MoviePlanningFactsResponse = try await planningRequestJSON(url: url)
        guard response.id == id else { throw TMDbError.decodingFailed }
        return MoviePlanningFacts(movieID: response.id,
                                  genreIDs: Set(response.genres.map(\.id)), runtimeMinutes: response.runtime)
    }

    func makePlanningFactsURL(id: Int) throws -> URL {
        try Self.planningFactsURL(movieID: id, apiKey: apiKey)
    }

    static func planningFactsURL(movieID: Int, apiKey: String) throws -> URL {
        guard !apiKey.isEmpty else { throw TMDbError.missingAPIKey }
        var components = URLComponents(string: "\(baseURLString)/movie/\(movieID)")
        components?.queryItems = [URLQueryItem(name: "api_key", value: apiKey),
                                 URLQueryItem(name: "language", value: "de-DE")]
        guard let url = components?.url else { throw TMDbError.invalidURL }
        return url
    }

    func fetchMoviePlanningProviders(id: Int, region: String) async throws -> TMDbWatchProvidersCountry? {
        guard let normalizedRegion = WatchProvidersRegionSettings.normalizedRegionCode(region) else {
            throw MoviePlanningCacheError.invalidRegion
        }
        let url = try makeURL(path: "movie/\(id)/watch/providers", queryItems: [try apiKeyQueryItem()])
        let response: TMDbWatchProvidersResponse = try await planningRequestJSON(url: url)
        guard response.id == id else { throw TMDbError.decodingFailed }
        return response.results[normalizedRegion]
    }

    private func planningRequestJSON<Value: Decodable & Sendable>(url: URL) async throws -> Value {
        guard DataSafetyRuntime.allowsLiveServices else { throw DataSafetyIsolationError.liveServiceDisabled }
        try Task.checkCancellation()
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw MoviePlanningTransportError.invalidResponse }
        try Self.validatePlanningHTTPResponse(http, now: Date())
        do { return try JSONDecoder().decode(Value.self, from: data) }
        catch { throw TMDbError.decodingFailed }
    }

    static func validatePlanningHTTPResponse(_ response: HTTPURLResponse, now: Date) throws {
        if response.statusCode == 429 {
            let retryAfter = planningRetryAfter(response.value(forHTTPHeaderField: "Retry-After"), now: now)
            throw MoviePlanningTransportError.rateLimited(retryAfter: retryAfter)
        }
        guard (200..<300).contains(response.statusCode) else {
            throw MoviePlanningTransportError.httpStatus(response.statusCode)
        }
    }

    static func planningRetryAfter(_ value: String?, now: Date) -> TimeInterval? {
        guard let value else { return nil }
        if let seconds = TimeInterval(value.trimmingCharacters(in: .whitespacesAndNewlines)), seconds.isFinite {
            return max(0, seconds)
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE',' dd MMM yyyy HH':'mm':'ss zzz"
        return formatter.date(from: value).map { max(0, $0.timeIntervalSince(now)) }
    }
}

nonisolated private struct MoviePlanningFactsResponse: Decodable, Sendable {
    let id: Int
    let genres: [TMDbGenre]
    let runtime: Int?
}
