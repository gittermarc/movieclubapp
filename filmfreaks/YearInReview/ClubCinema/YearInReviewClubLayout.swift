import CoreGraphics
internal import SwiftUI

/// The stage and image requests use the same sizes. Nothing here depends
/// on how many posters happen to be cached or which download finishes first.
@MainActor
struct YearInReviewClubLayout {
    let size: YearInReviewStorySize
    let page: YearInReviewStoryPage

    var isQuestion: Bool { page.scene == .quiz && page.quiz?.revealed == false }

    var stacksChoices: Bool {
        size.textSize > .large || size.artWidth < 225 ||
        page.reel.films.contains { $0.title.count > 16 }
    }

    var posterWidth: CGFloat {
        let width = max(1, size.artWidth)
        switch page.scene {
        case .quiz where isQuestion:
            return stacksChoices ? min(144, width * 0.48) : min(150, (width - 32) / 3)
        case .quiz:
            return page.club?.disputeCount == 1 ? min(204, width * 0.51) : min(132, width * 0.40)
        case .genres:
            let slots = page.club?.genres.map { $0.films.count }.max() ?? 1
            let cap: CGFloat = page.club?.genreCount == 1 ? 184 : 119
            return min(cap, width * (slots == 1 ? 0.49 : slots == 2 ? 0.40 : 0.297))
        case .award:
            return page.club?.awardCount == 1 ? max(1, size.width) : min(132, width * 0.40)
        case .memory:
            if page.memory?.revealed == false || page.personal?.gapCount == 1 { return max(1, size.width) }
            return min(132, width * 0.40)
        case .personalAward:
            return page.personal?.awardCount == 1 ? max(1, size.width) : min(132, width * 0.40)
        case .twin:
            return 0
        default:
            return width
        }
    }

    var prizeHeight: CGFloat { min(244, size.artWidth * 0.56) }
    var displaySize: CGFloat { max(22, min(49, size.artWidth * 0.125)) }
}

/// Large display lettering for short titles. Longer titles and accessibility
/// sizes use the wider text face and can grow to any number of lines.
struct YearInReviewClubTitle: View {
    let text: String
    let layout: YearInReviewClubLayout
    let solo: Bool

    var body: some View {
        Text(verbatim: text)
            .font(type)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 4)
            .padding(.bottom, 4)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var type: Font {
        if layout.size.textSize.isAccessibilitySize || text.count > 18 {
            return .custom("DMSans-Bold", size: 23, relativeTo: .title3)
        }
        let size = solo ? layout.displaySize : min(31, layout.displaySize)
        return .custom("PlayfairDisplay-Italic", size: size, relativeTo: .title)
    }
}
