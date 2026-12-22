import Foundation
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieRatingReviewThemeTests {
    @Test func standardMaterialAndSharedBorderKeepTheirOriginalFallbacks() {
        let display = DisplaySettings.transient()
        for opaque in [false, true] {
            for high in [false, true] {
                let context = AppearanceTestContext(.light, high: high, opaque: opaque)
                let standard = context.resolve(.standard, display)
                let expected: Color? = opaque ? Color(.secondarySystemBackground) : nil
                for palette in [nil, standard] {
                    let fill = MovieRatingCardStyle.opaqueSurface(accessibility: context.access, palette: palette)
                    #expect(fill == expected)
                }
                for emphasized in [false, true] {
                    let outline = MovieRatingCardStyle.border(tint: .blue, accessibility: context.access,
                                                              emphasized: emphasized)
                    let original = high ? Color.primary.opacity(0.65) : Color.blue.opacity(emphasized ? 0.34 : 0.18)
                    #expect(outline == original)
                }
            }
        }
    }

    @Test func reviewCardsAndInsetsStayOpaqueAndLegibleAcrossSchemes() throws {
        let display = DisplaySettings.transient()
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            display.applyPreset(preset)
            for scheme in [ColorScheme.light, .dark] {
                for high in [false, true] {
                    for opaque in [false, true] {
                        let context = AppearanceTestContext(scheme, high: high, opaque: opaque)
                        let palette = context.resolve(display.surfaceStyle, display, accent: .currentSetting)
                        for inset in [false, true] {
                            let fill = try #require(MovieRatingCardStyle.opaqueSurface(
                                accessibility: context.access, palette: palette, inset: inset))
                            #expect(fill == (inset ? palette.inset : palette.card))
                            let surface = context.sample(fill)
                            #expect(surface.opacity == 1)
                            for ink in [palette.text, palette.metadata, palette.accent] {
                                #expect(context.sample(ink).ratio(over: surface) >= 4.5)
                            }
                            for current in [false, true] {
                                let border = MovieRatingCardStyle.border(tint: .clear, accessibility: context.access,
                                                                         emphasized: current, palette: palette)
                                #expect(context.sample(border).ratio(over: surface) >= 3)
                                if high { #expect(border == palette.controlOutline) }
                            }
                        }
                    }
                }
            }
        }
    }

    @Test func groupMemberAndFullReviewFitNarrowWidthsAtMaximumType() throws {
        var short = RatingQualityLayoutSupport.rating(name: "Alex")
        short.comment = "Stark!"
        short.fazitScore = 4
        let paragraphs = Array(repeating: "Diese Szene bleibt mir lange in Erinnerung.", count: 15)
        let long = Rating(reviewerName: RatingQualityLayoutSupport.longName,
                          scores: [.action: 0], comment: paragraphs.joined(separator: "\n\n"))
        let contributions = [short, long]
        let summary = MovieRatingGroupSummary(ratings: contributions)
        #expect(summary.ratingsCount == 2 && summary.criteriaRatingsCount == 1 && summary.fazitRatingsCount == 1)
        #expect(summary.criterionRatingsCounts.count == 7)
        #expect(summary.criterionRatingsCounts.values.allSatisfy { $0 == 1 })
        #expect(long.averageScoreNormalizedTo10 == nil && long.fazitScore == nil)
        let movie = Movie(title: "Unter den Lichtern der Stadt", year: "2026", ratings: contributions)
        for preset in [DisplaySettings.AppearancePreset.redCarpet, .driveIn] {
            let display = DisplaySettings.transient()
            display.applyPreset(preset)
            let card = MovieRatingsGroupSummaryCard(summary: summary, tintColor: display.tintColor)
            let normal = try height(card, display: display, size: .large)
            let largest = try height(card, display: display, size: .accessibility5)
            #expect(largest > normal)
            for contribution in contributions {
                let route = MovieRatingReviewRoute(rating: contribution)
                let rating = try #require(MovieRatingReviewPresentation.rating(for: route, in: movie.ratings))
                let comment = try #require(MovieRatingReviewPresentation.comment(for: rating))
                #expect(comment == contribution.comment)
                let member = RatingQualityMemberHost(rating: rating)
                let reader = MovieRatingReviewReaderView(movie: movie, rating: rating, comment: comment,
                    member: nil, groupId: nil, isCurrentUser: true, tintColor: display.tintColor)
                _ = try height(member, display: display, size: .accessibility5)
                _ = try height(reader, display: display, size: .accessibility5)
            }
        }
    }

    private func height<V: View>(_ view: V, display: DisplaySettings, size: DynamicTypeSize) throws -> CGFloat {
        let page = view.modifier(MovieDetailAppearance())
            .environmentObject(display)
            .environment(\.colorScheme, display.preferredColorScheme ?? .light)
        let result = try RatingQualityLayoutSupport.measure(page, width: 280, size: size, opaque: true)
        #expect(result.width > 0 && result.width <= 280.5)
        #expect(result.height.isFinite && result.height > 0)
        return result.height
    }
}
