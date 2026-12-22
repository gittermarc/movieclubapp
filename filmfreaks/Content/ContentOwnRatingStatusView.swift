internal import SwiftUI

/// A projected contribution status, independent of the numeric group average.
struct ContentOwnRatingStatusView: View {
    let status: ContentOwnRatingStatus
    var movieId: UUID?
    var surfacePalette: AppearancePalette?

    var body: some View {
        if let title = Self.title(for: status) {
            Label(title, systemImage: icon)
                .font(.caption2)
                .foregroundStyle(surfacePalette?.metadata ?? .secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHint(status == .ambiguous
                    ? "Ältere Beiträge können diesem Mitglied nicht eindeutig zugeordnet werden."
                    : "")
                .accessibilityIdentifier("content.ownRatingStatus.\(movieId?.uuidString ?? "movie")")
        }
    }

    static func title(for status: ContentOwnRatingStatus) -> String? {
        switch status {
        case .submitted: return "Von mir bewertet"
        case .missing: return "Meine Bewertung fehlt"
        case .ambiguous: return "Eigene Zuordnung unklar"
        case .unavailable: return nil
        }
    }

    private var icon: String {
        switch status {
        case .submitted: return "checkmark.circle"
        case .missing: return "person.crop.circle.badge.questionmark"
        case .ambiguous: return "questionmark.circle"
        case .unavailable: return "person.crop.circle"
        }
    }
}
