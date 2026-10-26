//
//  TMDbMetadataCacheFileStore.swift
//  filmfreaks
//

import Foundation

actor TMDbMetadataCacheFileStore: TMDbMetadataCacheStore {
    private let fileManager: FileManager
    private let directory: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(baseDirectory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let cacheRoot = baseDirectory ?? (DataSafetyRuntime.requiresIsolation
            ? DataSafetyRuntime.makeIsolatedRoot(component: "metadata-cache")
            : fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!)
        self.directory = cacheRoot.appendingPathComponent("TMDbMetadata", isDirectory: true)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func read<Payload: Decodable & Sendable>(
        _ type: Payload.Type,
        for key: TMDbMetadataCacheKey,
        now: Date = Date()
    ) async -> TMDbMetadataCacheRead<Payload>? {
        let url = fileURL(for: key)
        guard fileManager.fileExists(atPath: url.path) else { return nil }

        do {
            let data = try Data(contentsOf: url)
            let entry = try decoder.decode(TMDbMetadataCacheEntry.self, from: data)
            let freshness = entry.freshness(now: now)

            if entry.isNegative {
                return TMDbMetadataCacheRead(entry: entry, freshness: freshness, payload: nil)
            }

            guard let payloadData = entry.payload else {
                try? fileManager.removeItem(at: url)
                return nil
            }

            let payload = try decoder.decode(Payload.self, from: payloadData)
            return TMDbMetadataCacheRead(entry: entry, freshness: freshness, payload: payload)
        } catch {
            try? fileManager.removeItem(at: url)
            return nil
        }
    }

    func write<Payload: Encodable & Sendable>(
        _ payload: Payload?,
        for key: TMDbMetadataCacheKey,
        policy: TMDbMetadataCachePolicy,
        now: Date = Date(),
        isNegative: Bool = false
    ) async {
        ensureDirectoryExists()
        do {
            let payloadData = try payload.map { try encoder.encode($0) }
            let dates = policy.dates(now: now)
            let entry = TMDbMetadataCacheEntry(
                key: key,
                createdAt: now,
                expiresAt: dates.expiresAt,
                staleUntil: dates.staleUntil,
                isNegative: isNegative,
                payload: payloadData
            )
            let data = try encoder.encode(entry)
            try data.write(to: fileURL(for: key), options: [.atomic])
        } catch {
            return
        }
    }

    /// Strict selection reads never repair, delete or replace unreadable bytes.
    func readRetainingBytes<Payload: Decodable & Sendable>(
        _ type: Payload.Type, for key: TMDbMetadataCacheKey, now: Date
    ) throws -> TMDbMetadataCacheRead<Payload>? {
        let url = fileURL(for: key)
        let bytes: Data
        do { bytes = try Data(contentsOf: url) }
        catch {
            let failure = error as NSError
            if failure.domain == NSCocoaErrorDomain && failure.code == NSFileReadNoSuchFileError { return nil }
            throw MoviePlanningCacheError.readFailed
        }
        do {
            let entry = try decoder.decode(TMDbMetadataCacheEntry.self, from: bytes)
            guard entry.key == key else { throw MoviePlanningCacheError.invalidEntry }
            let payload: Payload?
            if entry.isNegative {
                payload = nil
            } else {
                guard let data = entry.payload else { throw MoviePlanningCacheError.invalidEntry }
                payload = try decoder.decode(type, from: data)
            }
            return .init(entry: entry, freshness: entry.freshness(now: now), payload: payload)
        } catch let error as MoviePlanningCacheError {
            throw error
        } catch {
            throw MoviePlanningCacheError.readFailed
        }
    }

    /// A planning result never claims durable cache success from a Void write.
    /// Existing malformed envelopes remain untouched; domain files are never used.
    func writeVerified<Payload: Codable & Sendable>(
        _ payload: Payload?, for key: TMDbMetadataCacheKey,
        policy: TMDbMetadataCachePolicy, now: Date,
        isNegative: Bool = false, providerResult: String? = nil
    ) throws {
        let url = fileURL(for: key)
        if fileManager.fileExists(atPath: url.path) {
            do {
                let old = try decoder.decode(TMDbMetadataCacheEntry.self, from: Data(contentsOf: url))
                guard old.key == key else { throw MoviePlanningCacheError.invalidEntry }
                if let marker = old.providerResult, marker != "successful-response-v1" {
                    throw MoviePlanningCacheError.unsupportedVersion
                }
                if !old.isNegative, let oldPayload = old.payload {
                    _ = try decoder.decode(Payload.self, from: oldPayload)
                }
            } catch let error as MoviePlanningCacheError {
                throw error
            } catch {
                throw MoviePlanningCacheError.readFailed
            }
        }
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
            let dates = policy.dates(now: now)
            let entry = TMDbMetadataCacheEntry(
                key: key, createdAt: now, expiresAt: dates.expiresAt, staleUntil: dates.staleUntil,
                isNegative: isNegative, providerResult: providerResult,
                payload: try payload.map { try encoder.encode($0) }
            )
            let bytes = try encoder.encode(entry)
            try bytes.write(to: url, options: [.atomic])
            guard try Data(contentsOf: url) == bytes else { throw MoviePlanningCacheError.writeNotVerified }
        } catch let error as MoviePlanningCacheError {
            throw error
        } catch {
            throw MoviePlanningCacheError.writeNotVerified
        }
    }

    func writeConfirmedProviders(
        _ country: TMDbWatchProvidersCountry?, movieID: Int, regionCode: String?, now: Date
    ) throws {
        try writeVerified(
            country, for: .watchProviders(movieID: movieID, regionCode: regionCode),
            policy: country == nil ? .negativeWatchProviders : .watchProviders,
            now: now, isNegative: country == nil, providerResult: "successful-response-v1"
        )
    }

    /// Read only the requested details key, retaining corrupt or future bytes.
    /// The selection filter must distinguish failed reads from absent entries;
    /// the general cache reader's best-effort cleanup is inappropriate here.
    func selectionDetails(for movieID: Int, now: Date) async -> MovieSelectionCachedDetails {
        let key = TMDbMetadataCacheKey.movieDetails(movieID: movieID)
        let url = fileURL(for: key)
        do {
            let data = try Data(contentsOf: url)
            let entry = try decoder.decode(TMDbMetadataCacheEntry.self, from: data)
            guard entry.key == key else { return .init(status: .failed) }
            let freshness = entry.freshness(now: now)
            if entry.isNegative { return .init(status: .missing, cachedAt: entry.createdAt) }
            guard let payload = entry.payload else { return .init(status: .failed, cachedAt: entry.createdAt) }
            let details = try decoder.decode(TMDbMovieDetails.self, from: payload)
            guard details.id == movieID else { return .init(status: .failed, cachedAt: entry.createdAt) }
            let status: MovieSelectionCacheStatus
            switch freshness {
            case .fresh: status = .fresh
            case .stale: status = .stale
            case .expired: status = .expired
            }
            return .init(genreIDs: Set((details.genres ?? []).map(\.id).filter { $0 > 0 }),
                         runtimeMinutes: details.runtime, status: status, cachedAt: entry.createdAt)
        } catch {
            let error = error as NSError
            if error.domain == NSCocoaErrorDomain && error.code == NSFileReadNoSuchFileError {
                return .init(status: .missing)
            }
            return .init(status: .failed)
        }
    }

    func removeAll() async {
        try? fileManager.removeItem(at: directory)
        ensureDirectoryExists()
    }

    func totalSizeInBytes() async -> Int {
        totalSize(in: directory)
    }

    func cleanupExpiredEntries(now: Date = Date()) async {
        guard let files = cacheFiles() else { return }
        for file in files {
            do {
                let data = try Data(contentsOf: file)
                let entry = try decoder.decode(TMDbMetadataCacheEntry.self, from: data)
                if entry.freshness(now: now) == .expired {
                    try? fileManager.removeItem(at: file)
                }
            } catch {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    func cleanupCorruptedEntries() async {
        guard let files = cacheFiles() else { return }
        for file in files {
            do {
                let data = try Data(contentsOf: file)
                _ = try decoder.decode(TMDbMetadataCacheEntry.self, from: data)
            } catch {
                try? fileManager.removeItem(at: file)
            }
        }
    }

    private func ensureDirectoryExists() {
        if !fileManager.fileExists(atPath: directory.path) {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }

    private func fileURL(for key: TMDbMetadataCacheKey) -> URL {
        directory.appendingPathComponent(key.fileName, isDirectory: false)
    }

    private func cacheFiles() -> [URL]? {
        guard fileManager.fileExists(atPath: directory.path) else { return [] }
        return try? fileManager.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        )
    }

    private func totalSize(in directory: URL) -> Int {
        guard fileManager.fileExists(atPath: directory.path) else { return 0 }
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .fileSizeKey]
        guard let enumerator = fileManager.enumerator(
            at: directory,
            includingPropertiesForKeys: Array(keys),
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var total = 0
        for case let url as URL in enumerator {
            guard let values = try? url.resourceValues(forKeys: keys) else { continue }
            guard values.isRegularFile == true else { continue }
            total += values.fileSize ?? 0
        }
        return total
    }
}
