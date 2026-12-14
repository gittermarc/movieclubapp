import Foundation
internal import SwiftUI
import UIKit
@testable import filmfreaks

/// Each measurement owns its defaults and supplies image failures in memory.
/// No app stores, productive paths, process locale or system settings are used.
@MainActor
enum RatingQualityLayoutSupport {
    static let longName = "Alexandra Marie von den außergewöhnlich langen Familiennamen aus New York und Germering"

    static func rating(name: String? = nil, textOnly: Bool = false) -> Rating {
        let scores: [RatingCriterion: Int] = textOnly ? [:] : Dictionary(
            uniqueKeysWithValues: RatingCriterion.allCases.enumerated().map { ($0.element, $0.offset % 3 + 1) }
        )
        return Rating(
            reviewerName: name ?? longName,
            scores: scores,
            comment: "Ein persönlicher Eindruck ohne ausgelassene Gedanken.\n\nAuch dieser zweite Absatz gehört vollständig zur Rezension.",
            fazitScore: textOnly ? nil : 9,
            updatedAt: Date(timeIntervalSince1970: 1_728_000_000)
        )
    }

    static func measure<Content: View>(
        _ content: Content,
        width: Double,
        size: DynamicTypeSize = .large,
        opaque: Bool = false
    ) throws -> CGSize {
        let defaults = try TestUserDefaultsSuite(prefix: "rating-quality-layout")
        defer { defaults.clear() }
        let avatars = MemberAvatarImageClient(
            fileURL: { _, _ in URL(fileURLWithPath: "/rating-quality-no-file-access/avatar") },
            cache: MemberAvatarImageCache(read: { _ in throw URLError(.cancelled) })
        )
        let host = UIHostingController(rootView: content
            .environmentObject(DisplaySettings(defaults: defaults.defaults))
            .environment(\.locale, Locale(identifier: "de_DE"))
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
            .environment(\.dynamicTypeSize, size)
            .environment(\.displayScale, 2)
            .environment(\.colorScheme, opaque ? .dark : .light)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: opaque, increasedContrast: opaque
            ))
            .environment(\.memberAvatarImageClient, avatars)
            .environment(\.cachedImageClient, CachedImageClient(load: { _, _ in
                throw URLError(.cancelled)
            })))
        return host.sizeThatFits(in: CGSize(width: width, height: 50_000))
    }
}

struct RatingQualityMemberHost: View {
    @Namespace private var reviewNamespace
    let rating: Rating

    var body: some View {
        MovieRatingMemberCard(
            rating: rating, member: nil, groupId: nil, isCurrentUser: true,
            tintColor: .blue, reviewTransitionNamespace: reviewNamespace
        )
    }
}
