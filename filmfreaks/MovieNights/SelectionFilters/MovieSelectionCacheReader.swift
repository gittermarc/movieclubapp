import Foundation

/// One cache-only reader per selection session. Successful reads, missing keys
/// and errors are all memoized; repeated render/search/layout never rereads keys.
actor MovieSelectionCacheReader {
    typealias Read = @Sendable (Int) async -> MovieSelectionCachedDetails
    private let read: Read
    private var values: [Int: MovieSelectionCachedDetails] = [:]
    private var inFlight: [Int: Task<MovieSelectionCachedDetails, Never>] = [:]

    init(read: @escaping Read) { self.read = read }

    nonisolated static func live() -> MovieSelectionCacheReader {
        guard DataSafetyRuntime.allowsLiveServices else {
            return MovieSelectionCacheReader { _ in .init(status: .unavailable) }
        }
        let repository = TMDbMetadataRepository(cacheStore: TMDbMetadataCacheFileStore())
        return MovieSelectionCacheReader { id in await repository.cachedPlanningFacts(for: id, now: Date()) }
    }

    /// A caller supplies blocks of at most 32 known IDs. Each block yields a
    /// single coherent result, using no directory inventory or per-row tasks.
    func readBatch(_ movieIDs: [Int]) async -> [Int: MovieSelectionCachedDetails] {
        var result: [Int: MovieSelectionCachedDetails] = [:]
        for (index, id) in Set(movieIDs).filter({ $0 > 0 }).sorted().enumerated() {
            if Task.isCancelled { break }
            if index > 0 && index.isMultiple(of: 32) { await Task.yield() }
            if let value = values[id] { result[id] = value; continue }
            let task: Task<MovieSelectionCachedDetails, Never>
            if let pending = inFlight[id] {
                task = pending
            } else {
                let read = read
                task = Task { await read(id) }
                inFlight[id] = task
            }
            let value = await task.value
            values[id] = value
            inFlight[id] = nil
            result[id] = value
        }
        return result
    }
}
