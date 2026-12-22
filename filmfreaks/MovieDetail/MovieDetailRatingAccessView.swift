internal import SwiftUI

/// Both entries lead to the same root-owned session. This view only presents
/// the already projected draft status and never creates an editor.
struct MovieDetailRatingAccessView: View {
    @MovieDetailTheme private var theme
    let ownActionTitle: String
    let ratingsCount: Int
    let hasDraft: Bool
    let errorMessage: String?
    let onOwnRating: () -> Void
    let onGroupRatings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    ownButton
                    groupButton
                }
                .fixedSize(horizontal: true, vertical: false)

                VStack(alignment: .leading, spacing: 4) {
                    ownButton
                    groupButton
                }
            }

            if hasDraft {
                Label("Lokaler Bewertungsentwurf", systemImage: "square.and.pencil")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("rating.detail.draft")
            }

            if let errorMessage {
                MovieDetailWarningLabel(message: errorMessage)
                    .font(.caption)
                    .accessibilityIdentifier("rating.detail.draftError")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ownButton: some View {
        Button(action: onOwnRating) {
            Label(ownActionTitle, systemImage: "star.bubble")
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
        }
        .appearancePrimaryAction()
        .accessibilityIdentifier("rating.editor.open")
    }

    private var groupButton: some View {
        Button(action: onGroupRatings) {
            Label("Alle Bewertungen (\(ratingsCount))", systemImage: "person.2")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
        }
        .appearanceSecondaryAction()
        .accessibilityLabel("Alle Bewertungen, \(ratingsCount) Beiträge")
        .accessibilityIdentifier("rating.group.open")
    }
}
