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
    @MovieDetailTheme private var theme
    @MovieRatingScoreStyle private var scoreStyle
    let movie: Movie
    let rating: Rating
    let comment: String
    let member: User?
    let groupId: String?
    let isCurrentUser: Bool
    let tintColor: Color

    var body: some View {
        ZStack {
            MovieDetailCanvas()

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
        .modifier(MovieDetailBar())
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
        .modifier(MovieRatingCardFrame(tint: tintColor, radius: displaySettings.cardCornerRadius))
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
                .foregroundStyle(theme.text)
                .fixedSize(horizontal: false, vertical: true)

            Text(movie.year)
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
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
                    .foregroundStyle(theme.palette?.accent ?? tintColor)
                    .frame(minWidth: 34, minHeight: 34)
                    .background(theme.palette?.softAccent ?? tintColor.opacity(0.14), in: Circle())
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Rezension")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    Text("Persönlicher Eindruck von \(rating.reviewerName)")
                        .font(.caption)
                        .foregroundStyle(theme.metadata)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Text(comment)
                .font(.body)
                .foregroundStyle(theme.text)
                .lineSpacing(7)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieRatingCardFrame(tint: tintColor, radius: displaySettings.cardCornerRadius,
                                       material: .regularMaterial))
    }

    private var criteriaProfile: some View {
        MovieRatingCriteriaProfileView(
            rating: rating,
            tintColor: tintColor
        )
        .padding(displaySettings.metrics.cardPadding + 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(MovieRatingCardFrame(tint: tintColor, radius: displaySettings.cardCornerRadius))
    }

    private var ratingChip: some View {
        metricChip(
            title: "Kriterien",
            value: MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10),
            pair: AppearanceColorPair(
                fill: theme.palette?.softAccent ?? tintColor.opacity(accessibility.increasedContrast ? 0.18 : 0.11),
                foreground: theme.palette?.accent ?? .primary
            ),
            titleColor: theme.metadata
        )
        .accessibilityLabel("Kriterienmittel, \(rating.averageScoreNormalizedTo10 == nil ? "Kein Zahlenwert vergeben" : MovieRatingPresentation.scoreText(rating.averageScoreNormalizedTo10))")
    }

    private var fazitChip: some View {
        metricChip(
            title: "Fazit",
            value: MovieRatingFazitScale.scoreText(rating.fazitScore),
            pair: scoreStyle.badge(color: MovieRatingFazitScale.color(for: rating.fazitScore),
                                   selected: (rating.fazitScore ?? 0) > 0)
        )
        .accessibilityLabel("Fazit, \(MovieRatingFazitScale.scoreText(rating.fazitScore))")
    }

    private func metricChip(title: String, value: String, pair: AppearanceColorPair,
                            titleColor: Color? = nil) -> some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing / 2) {
            Text(title).foregroundStyle(titleColor ?? pair.foreground)
                .fixedSize(horizontal: false, vertical: true)

            Text(value).fontWeight(.bold).foregroundStyle(pair.foreground)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption)
        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
        .padding(.vertical, displaySettings.metrics.chipVerticalPadding)
        .background(pair.fill, in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        .accessibilityElement(children: .ignore)
    }
}
