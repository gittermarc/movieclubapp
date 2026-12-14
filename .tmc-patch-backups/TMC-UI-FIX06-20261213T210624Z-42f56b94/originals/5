internal import SwiftUI

struct ClubHomeDraftsView: View {
    let home: ClubHomeSnapshot
    let catalog: RatingDraftCatalogSnapshot
    let presentation: ClubRatingDraftPresentation
    @EnvironmentObject private var model: ClubHomeModel
    @EnvironmentObject private var drafts: RatingDraftCatalogModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.appNavigation) private var navigate

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            if !presentation.resumable.isEmpty {
                Text("Bewertung fortsetzen").font(.headline).accessibilityAddTraits(.isHeader)
                ForEach(presentation.preview) { row in
                    ClubRatingDraftRow(row: row, context: home.context) { selection in
                        navigate(.club(.init(context: home.context, action: .resumeRating(selection))))
                    }
                }
            }
            ClubRatingDraftReadStatus(presentation: presentation) {
                guard model.contextProvider?() == home.context, drafts.isCurrent(catalog) else { return }
                drafts.retryFailedReads()
            }
            if presentation.showsAllDrafts {
                ClubHomeSecondaryButton(title: "Alle Entwürfe", systemImage: "square.stack") {
                    navigate(.club(.init(context: home.context, action: .ratingDrafts)))
                }
                .accessibilityIdentifier("shell.club.drafts.all")
            }
        }
        .accessibilityIdentifier("shell.club.drafts")
    }
}
