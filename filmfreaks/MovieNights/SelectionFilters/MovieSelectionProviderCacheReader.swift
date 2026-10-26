import Foundation

/// Cache-only reads, memoized by movie AND region. The session supplies small
/// blocks; this reader never starts a transport or enumerates the whole cache.
actor MovieSelectionProviderCacheReader {
    typealias Read = @Sendable (Int, String) async -> MoviePlanningProvidersResult
    nonisolated private struct Key: Hashable { let movieID: Int; let regionCode: String }
    private let read: Read
    private var values: [Key: MovieSelectionProviderFacts] = [:]
    private var inFlight: [Key: Task<MovieSelectionProviderFacts, Never>] = [:]

    init(read: @escaping Read) { self.read = read }

    nonisolated static func live() -> MovieSelectionProviderCacheReader {
        guard DataSafetyRuntime.allowsLiveServices else {
            return MovieSelectionProviderCacheReader { _, _ in
                .init(country: nil, outcome: .unknown, status: .unavailable, cachedAt: nil)
            }
        }
        let repository = TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore())
        return MovieSelectionProviderCacheReader { id, region in
            guard DataSafetyRuntime.allowsLiveServices else {
                return .init(country: nil, outcome: .unknown, status: .unavailable, cachedAt: nil)
            }
            return await repository.cachedPlanningProviders(for: id, regionCode: region, now: Date())
        }
    }

    func readBatch(_ movieIDs: [Int], regionCode: String) async -> [Int: MovieSelectionProviderFacts] {
        guard let region = MovieSelectionStreamingFilter(regionCode: regionCode).normalizedRegionCode else { return [:] }
        var output: [Int: MovieSelectionProviderFacts] = [:]
        for (index, id) in Set(movieIDs).filter({ $0 > 0 }).sorted().enumerated() {
            guard !Task.isCancelled else { break }
            if index > 0 && index.isMultiple(of: 32) { await Task.yield() }
            let key = Key(movieID: id, regionCode: region)
            if let value = values[key] { output[id] = value; continue }
            let task: Task<MovieSelectionProviderFacts, Never>
            if let existing = inFlight[key] { task = existing }
            else {
                let read = read
                task = Task { MovieSelectionProviderFacts(regionCode: region, result: await read(id, region)) }
                inFlight[key] = task
            }
            let value = await task.value
            values[key] = value
            inFlight[key] = nil
            output[id] = value
        }
        return output
    }
}
