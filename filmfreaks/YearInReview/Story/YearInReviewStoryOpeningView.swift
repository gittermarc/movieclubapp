import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewStoryOpeningView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let layout: YearInReviewPosterLayout
    let gallery: YearInReviewPosterGallery
    let animate: Bool

    var body: some View {
        let billing = YearInReviewStoryBilling(page: page)
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "sparkle")
                Text("THE MOVIE CLUB").tracking(1.35)
                Image(systemName: "sparkle")
            }
            .font(YearInReviewStoryStyle.mono)
            .foregroundStyle(style.accent)
            Text(style.personal ? "Mein Filmjahr" : "Unser Filmjahr")
                .font(.custom("PlayfairDisplay-Italic", size: min(46, layout.width * 0.11), relativeTo: .title))
                .padding(.bottom, 5)
            VStack(spacing: -layout.width * 0.08) {
                YearInReviewStoryNumeralView(value: page.year, style: style, width: layout.width)
                YearInReviewPosterFanView(layout: layout, gallery: gallery, animate: animate, accent: style.accent)
                    .id(page.reel.token)
            }
            Text(verbatim: billing.films)
                .font(.custom("DMSans-Bold", size: 23, relativeTo: .title3))
            Text(verbatim: billing.contributions)
                .font(YearInReviewStoryStyle.copy)
            Text(verbatim: page.cutoff)
                .tracking(0.8)
                .textCase(.uppercase)
                .font(YearInReviewStoryStyle.mono)
                .padding(.top, 5)
        }
    }
}
