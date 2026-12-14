import Foundation
internal import SwiftUI
import UIKit
@testable import filmfreaks

/// Every host owns its display defaults; image bytes never leave memory.
@MainActor
enum TimelineQualityTestSupport {
    static let longTitle = "Der vollständige außergewöhnlich lange Filmtitel über unsere gemeinsame Reise durch New York und die unvergesslichen Geschichten aller Freunde"
    static let longLocation = "Im großen gemeinsamen Wohnzimmer bei Alexandra und Maximilian in der langen Straße am anderen Ende von Germering bei München"

    static func movie(longText: Bool = false, posterPath: String? = nil, dated: Bool = true) -> Movie {
        Movie(
            title: longText ? longTitle : "Ein Film", year: "2026", tmdbRating: 8.7,
            posterPath: posterPath,
            watchedDate: dated ? Date(timeIntervalSince1970: 1_728_000_000) : nil,
            watchedLocation: longText ? longLocation : "Germering"
        )
    }

    static func presentation(
        _ movie: Movie, showRatings: Bool = true,
        showTMDb: Bool = true, mode: RatingDisplayMode = .ratingAverage
    ) -> TimelineCardPresentation {
        TimelineCardPresentation(
            movie: movie, showRatings: showRatings, showTMDbRatingsInLists: showTMDb,
            ratingDisplayMode: mode, locale: Locale(identifier: "de_DE"),
            calendar: Calendar(identifier: .gregorian), timeZone: TimeZone(secondsFromGMT: 0)!
        )
    }

    static func card(_ movie: Movie) -> TimelinePosterCardView {
        TimelinePosterCardView(movie: movie, cardAspectRatio: 2.0 / 3.0,
                               parallaxStrength: 0.12, parallaxClamp: 26)
    }

    static func measure<Content: View>(
        _ content: Content, width: Double, size: DynamicTypeSize = .large,
        reduceMotion: Bool = true, opaque: Bool = false
    ) throws -> CGSize {
        let defaults = try TestUserDefaultsSuite(prefix: "timeline-quality-layout")
        defer { defaults.clear() }
        let images = CachedImageClient(load: { _, _ in
            return .data(ImageArtworkTestSupport.png)
        })
        let host = UIHostingController(rootView: content
            .environmentObject(DisplaySettings(defaults: defaults.defaults))
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
            .environment(\.dynamicTypeSize, size)
            .environment(\.displayScale, 2)
            .environment(\.colorScheme, opaque ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: reduceMotion, reduceTransparency: opaque, increasedContrast: opaque
            ))
            .environment(\.cachedImageClient, images))
        return host.sizeThatFits(in: CGSize(width: width, height: 50_000))
    }

}
