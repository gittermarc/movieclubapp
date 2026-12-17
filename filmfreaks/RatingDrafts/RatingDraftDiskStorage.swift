import Foundation

/// All JSON work and I/O runs off the MainActor, in submission order. Generations
/// additionally prevent an obsolete, cancelled writer from resurrecting a removed draft.
nonisolated final class RatingDraftDiskStorage: @unchecked Sendable {
    private let rootURL: URL
    private let fileAccess: any RatingDraftFileAccess
    private let queue = DispatchQueue(label: "filmfreaks.rating-drafts", qos: .utility)
    private var generations: [RatingDraftKey: UInt64] = [:]

    init(rootURL: URL, fileAccess: any RatingDraftFileAccess) {
        self.rootURL = rootURL
        self.fileAccess = fileAccess
    }

    func load(key: RatingDraftKey) async throws -> RatingDraft? {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<RatingDraft?, any Error>) in
            queue.async { [self] in
                continuation.resume(with: Result { try read(key: key, at: url(for: key)) })
            }
        }
    }

    /// A bounded, serial off-main job. Each key keeps its own result, so one
    /// damaged file cannot hide other drafts or become an empty success.
    func load(keys: [RatingDraftKey]) async -> [RatingDraftKey: Result<RatingDraft?, any Error>] {
        await withCheckedContinuation { continuation in
            queue.async { [self] in
                var results: [RatingDraftKey: Result<RatingDraft?, any Error>] = [:]
                var resolver = RatingDraftPathResolver(root: rootURL, files: fileAccess)
                for key in keys {
                    results[key] = Result { try read(key: key, at: resolver.url(for: key)) }
                }
                continuation.resume(returning: results)
            }
        }
    }

    func write(_ draft: RatingDraft, generation: UInt64) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            queue.async { [self] in
                let result = Result<Void, any Error> {
                    guard generation >= generations[draft.key, default: 0] else { return }
                    generations[draft.key] = generation
                    try validate(draft, key: draft.key)
                    // Never replace a damaged or future-version file with an empty/new draft.
                    let target = try url(for: draft.key)
                    _ = try read(key: draft.key, at: target)
                    let encoder = JSONEncoder()
                    encoder.outputFormatting = [.sortedKeys]
                    try fileAccess.writeDataAtomically(encoder.encode(draft), to: target)
                }
                continuation.resume(with: result)
            }
        }
    }

    func remove(key: RatingDraftKey, generation: UInt64) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, any Error>) in
            queue.async { [self] in
                let result = Result<Void, any Error> {
                    guard generation >= generations[key, default: 0] else { return }
                    generations[key] = generation
                    let target = try url(for: key)
                    _ = try read(key: key, at: target)
                    try fileAccess.removeFileIfPresent(at: target)
                }
                continuation.resume(with: result)
            }
        }
    }

    private func read(key: RatingDraftKey, at target: URL) throws -> RatingDraft? {
        guard let data = try fileAccess.readDataIfPresent(at: target) else { return nil }
        let draft = try JSONDecoder().decode(RatingDraft.self, from: data)
        try validate(draft, key: key)
        return draft
    }

    private func validate(_ draft: RatingDraft, key: RatingDraftKey) throws {
        guard draft.schemaVersion == RatingDraft.currentSchemaVersion else {
            throw RatingDraftPersistenceError.unsupportedVersion(draft.schemaVersion)
        }
        guard draft.key == key else { throw RatingDraftPersistenceError.identityMismatch }
        guard draft.updatedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw RatingDraftPersistenceError.invalidTimestamp
        }
    }

    private func url(for key: RatingDraftKey) throws -> URL {
        var resolver = RatingDraftPathResolver(root: rootURL, files: fileAccess)
        return try resolver.url(for: key)
    }
}
