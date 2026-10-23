internal import SwiftUI

struct ClubRatingDraftRow: View {
    let row: ClubRatingDraftPresentation.Row
    let context: ClubHomeContext
    let resume: (ClubRatingDraftSelection) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ScaledMetric(relativeTo: .body) private var posterWidth: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var minimumTextWidth: CGFloat = 160

    var body: some View {
        ClubHomePosterLayout(posterWidth: posterWidth, minimumTextWidth: minimumTextWidth,
            spacing: displaySettings.metrics.compactRowHStackSpacing,
            forceVertical: dynamicTypeSize.isAccessibilitySize) {
            ClubHomePosterView(path: row.movie.posterPath, pointWidth: posterWidth,
                requestIdentity: context.clubImageIdentity + "|draft|" + row.id.uuidString)
            VStack(alignment: .leading, spacing: 5) {
                Text(row.movie.title).font(.headline)
                Text(row.isSubmittedChange ? "Angefangene Änderung" : "Noch nicht abgegeben")
                    .font(.subheadline).foregroundStyle(.secondary)
                    .accessibilityIdentifier("shell.club.draft.kind.\(row.id.uuidString)")
                if let date = row.summary.updatedAt {
                    Text("Geändert: \(date.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if case .failed(let message) = row.summary.status {
                    Label(message, systemImage: "exclamationmark.triangle")
                        .font(.caption).foregroundStyle(.secondary)
                }
                if let selection = row.selection {
                    Button { resume(selection) } label: {
                        Label("Fortsetzen", systemImage: "square.and.pencil")
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Bewertung für \(row.movie.title) fortsetzen")
                    .accessibilityHint("Öffnet deinen aktuellen Entwurf im vorhandenen Bewertungseditor.")
                    .accessibilityIdentifier("shell.club.draft.resume.\(row.id.uuidString)")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shell.club.draft.row.\(row.id.uuidString)")
    }
}
