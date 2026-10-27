//
//  MovieRatingMemberCard.swift
//  filmfreaks
//
//  Compact member rating with a dedicated review preview.
//

internal import SwiftUI

struct MovieRatingMemberCard: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailAccessibility private var accessibility

    let rating: Rating
    let member: User?
    let groupId: String?
    let isCurrentUser: Bool
    let tintColor: Color
    let reviewTransitionNamespace: Namespace.ID

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            reviewerHeader

            if let comment = MovieRatingReviewPresentation.comment(for: rating) {
                MovieRatingReviewExcerptView(
                    ratingID: rating.id,
                    reviewerName: rating.reviewerName,
                    comment: comment,
                    tintColor: tintColor,
                    transitionNamespace: reviewTransitionNamespace
                )
            }

            fazitPanel

            MovieRatingCriteriaProfileView(
                rating: rating,
                tintColor: tintColor
            )
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .fontDesign(displaySettings.preferredFontDesign)
        .background(MovieRatingCardStyle.surface(.thinMaterial, accessibility: accessibility), in: cardShape)
        .overlay {
            cardShape.stroke(
                MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility, emphasized: isCurrentUser),
                lineWidth: 1
            )
        }
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
    }

    @ViewBuilder
    private var reviewerHeader: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedReviewerHeader
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                    reviewerIdentity
                    Spacer(minLength: displaySettings.metrics.cardInnerSpacing)
                    scoreChip
                }
                .fixedSize(horizontal: true, vertical: false)

                stackedReviewerHeader
            }
        }
    }

    private var stackedReviewerHeader: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            reviewerIdentity
            scoreChip
        }
    }

    private var reviewerIdentity: some View {
        MovieRatingReviewerIdentityView(
            rating: rating, member: member, groupId: groupId,
            isCurrentUser: isCurrentUser, tintColor: tintColor, avatarSize: 40
        )
    }

    private var scoreChip: some View {
        Text(MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10))
            .font(.caption.weight(.bold))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
            .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
            .background(tintColor.opacity(0.12), in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
            .accessibilityLabel("Kriterienmittel, \(rating.averageScoreNormalizedTo10 == nil ? "Kein Zahlenwert vergeben" : MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10))")
    }

    @ViewBuilder
    private var fazitPanel: some View {
        if let fazitScore = rating.fazitScore {
            let color = MovieRatingFazitScale.color(for: fazitScore)

            HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                Image(systemName: "sparkles")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(color)
                    .frame(width: 34, height: 34)
                    .background(color.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Fazit")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("\(fazitScore) / 10")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(color)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)
            }
            .padding(displaySettings.metrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(accessibility.increasedContrast ? 0.18 : 0.11), in: cardShape)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Fazit, \(fazitScore) von 10")
        } else {
            HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)

                Text("Fazit nicht vergeben")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(displaySettings.metrics.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(accessibility.increasedContrast ? 0.16 : 0.08), in: cardShape)
        }
    }

}
