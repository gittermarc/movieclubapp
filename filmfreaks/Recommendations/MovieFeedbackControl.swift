import Foundation

/// A group fence lives outside both the historical collection directory and
/// the removable payload. It contains no member, movie, time or activation.
nonisolated enum MovieFeedbackPhase: String, Codable, Sendable {
    case prepared
    case ended
    case cleaning
    case removed
}

private nonisolated struct MovieFeedbackControl: Codable {
    nonisolated struct Header: Decodable { let version: Int }
    let version: Int
    let groupKey: String
    let groupID: String?
    let phase: MovieFeedbackPhase
}

extension MovieFeedbackArchive {
    private func marker(_ id: String) -> URL {
        controlDirectory.appendingPathComponent(Self.groupKey(id) + ".json")
    }

    private func control(at url: URL) throws -> MovieFeedbackControl? {
        let exists = try controlFileExists(url)
        guard let data = try files.readDataIfPresent(at: url) else {
            guard !exists else { throw MovieFeedbackError.unavailable }
            return nil
        }
        let decoder = JSONDecoder()
        guard let header = try? decoder.decode(MovieFeedbackControl.Header.self, from: data),
              header.version > 0 else { throw MovieFeedbackError.corrupt }
        guard header.version == 1 else { throw MovieFeedbackError.unsupportedVersion(header.version) }
        guard let value = try? decoder.decode(MovieFeedbackControl.self, from: data) else {
            throw MovieFeedbackError.corrupt
        }
        guard url.lastPathComponent == value.groupKey + ".json" else {
            throw MovieFeedbackError.identityMismatch
        }
        if value.phase == .removed {
            guard value.groupID == nil else { throw MovieFeedbackError.corrupt }
        } else {
            guard let id = value.groupID, MovieFeedbackScope.canonical(id) == id,
                  Self.groupKey(id) == value.groupKey else { throw MovieFeedbackError.identityMismatch }
        }
        return value
    }

    func phase(for id: String) throws -> MovieFeedbackPhase? {
        guard MovieFeedbackScope.canonical(id) == id else { throw MovieFeedbackError.identityMismatch }
        guard let value = try control(at: marker(id)) else { return nil }
        guard value.phase == .removed || value.groupID == id else { throw MovieFeedbackError.identityMismatch }
        return value.phase
    }

    func record(_ phase: MovieFeedbackPhase, for id: String) throws {
        let value = MovieFeedbackControl(version: 1, groupKey: Self.groupKey(id),
                                         groupID: phase == .removed ? nil : id, phase: phase)
        let bytes = try JSONEncoder().encode(value)
        let url = marker(id)
        try validateControlPath(url)
        do {
            try files.writeDataAtomically(bytes, to: url)
        } catch {
            // An error may arrive after the atomic replacement. Prove the result below.
        }
        guard try self.phase(for: id) == phase else { throw MovieFeedbackError.unconfirmed }
    }

    func releaseReservation(for id: String, lease: MovieFeedbackLease?) throws {
        guard let current = try phase(for: id) else { return }
        guard current == .prepared else { throw MovieFeedbackError.blocked }
        try lease?.check()
        // Only a validated regular file can reach this point.
        do {
            try files.removeDirectoryIfPresent(at: marker(id))
        } catch {
            guard try phase(for: id) == nil else { throw MovieFeedbackError.unconfirmed }
            return
        }
        guard try phase(for: id) == nil else { throw MovieFeedbackError.unconfirmed }
    }

    /// Only control files are enumerated, once on launch or on explicit retry.
    /// A broken marker must not prevent recovery of a different group.
    func pendingRemovals() throws -> MovieFeedbackRecovery {
        try validateControlPath(controlDirectory)
        let names: [String]
        do {
            names = try FileManager.default.contentsOfDirectory(atPath: controlDirectory.path)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return MovieFeedbackRecovery()
        }
        var result = MovieFeedbackRecovery()
        for name in names where name.hasSuffix(".json") {
            do {
                let url = controlDirectory.appendingPathComponent(name)
                guard let entry = try control(at: url), let id = entry.groupID else { continue }
                result.pending[id] = entry.phase
            } catch {
                result.inventoryFailed = true
            }
        }
        return result
    }
}
