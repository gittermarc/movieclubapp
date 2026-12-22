internal import SwiftUI

struct ClubRatingDraftReadStatus: View {
    let presentation: ClubRatingDraftPresentation
    let retry: () -> Void
    @ClubHomeTheme private var colors

    var body: some View {
        if presentation.status == .unavailable {
            Text("Entwürfe sind gerade nicht verfügbar. Prüfe Profil und Datenstatus im Club.")
                .font(.subheadline).foregroundStyle(colors.details)
                .accessibilityIdentifier("shell.club.drafts.unavailable")
        } else if presentation.status == .loading {
            Label("Entwürfe werden geladen", systemImage: "hourglass")
                .font(.subheadline).foregroundStyle(colors.details)
                .accessibilityIdentifier("shell.club.drafts.loading")
        }
        if !presentation.problems.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                Text("Einige Entwürfe sind nicht vollständig verfügbar. Lesbare Entwürfe kannst du weiter bearbeiten.")
                    .font(.subheadline)
                ForEach(presentation.problems.prefix(3)) { row in
                    if case .failed(let message) = row.summary.status {
                        Text("\(row.movie.title): \(message)").font(.caption)
                            .accessibilityIdentifier("shell.club.drafts.problem.\(row.id.uuidString)")
                    }
                }
                Button("Lesen erneut versuchen", systemImage: "arrow.clockwise", action: retry)
                    .frame(minHeight: 44)
                    .accessibilityHint("Liest nur fehlgeschlagene Entwurfsdateien erneut.")
                    .accessibilityIdentifier("shell.club.drafts.retry")
            }
            .foregroundStyle(colors.details)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("shell.club.drafts.problems")
        }
    }
}
