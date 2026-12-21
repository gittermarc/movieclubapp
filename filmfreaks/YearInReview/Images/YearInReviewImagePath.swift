import Foundation

/// TMDb artwork keys are single file names. Never interpret a stored URL,
/// query, escaped separator or path component as part of a public cache key.
nonisolated enum YearInReviewImagePath {
    private static let allowed = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_."
    )

    static func checked(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.dropFirst(trimmed.hasPrefix("/") ? 1 : 0)
        guard !name.isEmpty, !name.hasPrefix("."), !name.contains(".."),
              name.unicodeScalars.allSatisfy({ allowed.contains($0) }) else { return nil }
        return "/\(name)"
    }
}
