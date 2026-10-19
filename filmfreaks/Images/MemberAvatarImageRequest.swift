import Foundation

/// The versioned URL is only an in-memory image identity. The persisted avatar
/// file and member JSON keep their existing paths and formats.
nonisolated enum MemberAvatarImageRequest {
    static func url(fileURL: URL, groupId: String?, memberId: UUID, version: String?) -> URL? {
        guard fileURL.isFileURL, let version,
              !version.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              var parts = URLComponents(url: fileURL, resolvingAgainstBaseURL: false) else { return nil }
        parts.queryItems = [
            URLQueryItem(name: "group", value: GroupScopedStorage.selectedUserGroupKey(for: groupId)),
            URLQueryItem(name: "member", value: memberId.uuidString.lowercased()),
            URLQueryItem(name: "version", value: version)
        ]
        return parts.url
    }

    static func fileURL(from requestURL: URL) -> URL? {
        guard requestURL.isFileURL,
              var parts = URLComponents(url: requestURL, resolvingAgainstBaseURL: false) else { return nil }
        parts.query = nil
        parts.fragment = nil
        return parts.url
    }
}

/// The default source has no transport: all file I/O runs on this serial actor.
actor MemberAvatarFileReader {
    static let shared = MemberAvatarFileReader()

    func read(_ requestURL: URL) async throws -> Data {
        try Task.checkCancellation()
        guard let file = MemberAvatarImageRequest.fileURL(from: requestURL) else {
            throw URLError(.badURL)
        }
        return try Data(contentsOf: file)
    }
}
