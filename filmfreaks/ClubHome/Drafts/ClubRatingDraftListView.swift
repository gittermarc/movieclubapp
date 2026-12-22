internal import SwiftUI

/// The existing Club stack owns this screen; it shares the shell's catalog and
/// sends every resume through the same guarded shell/editor path as Home.
struct ClubRatingDraftListView: View {
    @EnvironmentObject private var homeModel: ClubHomeModel
    @EnvironmentObject private var catalog: RatingDraftCatalogModel
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appNavigation) private var navigate
    @ClubHomeTheme private var colors

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.rowPadding) {
                if let home = homeModel.snapshot {
                    content(home)
                } else {
                    ClubHomeStatusView(title: "Entwürfe werden vorbereitet",
                        message: "Gruppe und Profil werden geprüft.", isLoading: true)
                }
            }
            .appSectionReadableWidth(maximum: ClubHomeLayoutPolicy.maximumReadableWidth)
            .padding(displaySettings.metrics.rowPadding + 6)
        }
        .background(colors.canvas.ignoresSafeArea())
        .foregroundStyle(colors.text)
        .fontDesign(displaySettings.preferredFontDesign)
        .tint(colors.accent)
        .navigationTitle("Bewertungsentwürfe")
        .accessibilityIdentifier("shell.club.drafts.list")
    }

    @ViewBuilder
    private func content(_ home: ClubHomeSnapshot) -> some View {
        if !home.context.hasPersonalContext {
            ContentUnavailableView("Profil auswählen", systemImage: "person.crop.circle",
                description: Text("Wähle dein Profil in der Club-Kontextzeile, um deine Entwürfe zu sehen."))
        } else {
            let snapshot = catalog.snapshot
            let presentation = ClubRatingDraftPresentation.project(home: home, catalog: snapshot, movies: movieStore.movies)
            ClubRatingDraftReadStatus(presentation: presentation) {
                guard homeModel.contextProvider?() == home.context, catalog.isCurrent(snapshot) else { return }
                catalog.retryFailedReads()
            }
            if presentation.status == .loaded, presentation.rows.isEmpty {
                ContentUnavailableView("Keine Bewertungsentwürfe", systemImage: "square.and.pencil",
                    description: Text("Angefangene Bewertungen erscheinen hier. Sie sind noch nicht abgegeben."))
                    .accessibilityIdentifier("shell.club.drafts.empty")
            } else {
                Text("Lokale Entwürfe sind noch nicht abgegeben. Änderungen ersetzen eine vorhandene Bewertung erst beim Speichern.")
                    .font(.subheadline).foregroundStyle(colors.details)
                ForEach(presentation.rows.filter { $0.summary.status != .loading }) { row in
                    ClubRatingDraftRow(row: row, context: home.context) { selection in
                        navigate(.club(.init(context: home.context, action: .resumeRating(selection))))
                    }
                    ClubHomeDivider()
                }
            }
        }
    }
}
