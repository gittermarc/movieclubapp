//
//  MovieRatingReviewReaderView.swift
//  filmfreaks
//
//  Focused, editorial reading view for a complete member review.
//

internal import SwiftUI

struct MovieRatingReviewReaderView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @MovieDetailAccessibility private var accessibility
    let movie: Movie
    let rating: Rating
    let comment: String
    let member: User?
    let groupId: String?
    let isCurrentUser: Bool
    let tintColor: Color

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    Color(.systemGroupedBackground),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing + 4) {
                    filmContext
                    authorContext
                    reviewText
                    criteriaProfile
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .padding(displaySettings.metrics.cardPadding + 4)
                .fontDesign(displaySettings.preferredFontDesign)
            }
        }
        .navigationTitle("Rezension")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var filmContext: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                stackedFilmContext
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
                        poster
                        filmInformation
                    }
                    .fixedSize(horizontal: true, vertical: false)

                    stackedFilmContext
                }
            }
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MovieRatingCardStyle.surface(.thinMaterial, accessibility: accessibility), in: cardShape)
        .overlay {
            cardShape.stroke(MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility), lineWidth: 1)
        }
    }

    private var stackedFilmContext: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            poster
            filmInformation
        }
    }

    private var poster: some View {
        MovieRatingPosterThumbnailView(
            movie: movie, width: 78, height: 116,
            cornerRadius: displaySettings.posterCornerRadius
        )
    }

    private var filmInformation: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text(movie.title)
                .font(.title3.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)

            Text(movie.year)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            metricChips
        }
    }

    @ViewBuilder
    private var metricChips: some View {
        if dynamicTypeSize.isAccessibilitySize {
            stackedMetricChips
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: displaySettings.metrics.cardInnerSpacing) {
                    ratingChip
                    fazitChip
                }
                .fixedSize(horizontal: true, vertical: false)

                stackedMetricChips
            }
        }
    }

    private var stackedMetricChips: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            ratingChip
            fazitChip
        }
    }

    private var authorContext: some View {
        MovieRatingReviewerIdentityView(
            rating: rating, member: member, groupId: groupId,
            isCurrentUser: isCurrentUser, tintColor: tintColor,
            avatarSize: 48, showsReviewFallback: true
        )
    }

    private var reviewText: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.rowHStackSpacing) {
            HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                Image(systemName: "quote.opening")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(tintColor)
                    .frame(width: 34, height: 34)
                    .background(tintColor.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Rezension")
                        .font(.headline.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    Text("Persönlicher Eindruck von \(rating.reviewerName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(comment)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(7)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MovieRatingCardStyle.surface(.regularMaterial, accessibility: accessibility), in: cardShape)
        .overlay {
            cardShape.stroke(MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility), lineWidth: 1)
        }
    }

    private var criteriaProfile: some View {
        MovieRatingCriteriaProfileView(
            rating: rating,
            tintColor: tintColor
        )
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(MovieRatingCardStyle.surface(.thinMaterial, accessibility: accessibility), in: cardShape)
        .overlay {
            cardShape.stroke(MovieRatingCardStyle.border(tint: tintColor, accessibility: accessibility), lineWidth: 1)
        }
    }

    private var ratingChip: some View {
        metricChip(
            title: "Kriterien",
            value: MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10),
            color: tintColor
        )
        .accessibilityLabel("Kriterienmittel, \(rating.averageScoreNormalizedTo10 == nil ? "Kein Zahlenwert vergeben" : MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10))")
    }

    private var cardShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius, style: .continuous)
    }

    private var fazitChip: some View {
        metricChip(
            title: "Fazit",
            value: MovieRatingFazitScale.scoreText(rating.fazitScore),
            color: MovieRatingFazitScale.color(for: rating.fazitScore)
        )
        .accessibilityLabel("Fazit, \(MovieRatingFazitScale.scoreText(rating.fazitScore))")
    }

    private func metricChip(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing / 2) {
            Text(title).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(value).fontWeight(.bold).foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption)
        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
        .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
        .background(color.opacity(accessibility.increasedContrast ? 0.18 : 0.11), in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        .accessibilityElement(children: .ignore)
    }
}
