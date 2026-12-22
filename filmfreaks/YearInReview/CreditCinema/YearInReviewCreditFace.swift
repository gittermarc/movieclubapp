import CoreGraphics
import Foundation
internal import SwiftUI

/// A purely decorative image. A missing portrait is a typeset initial
/// from the resolved credit, never an illustration of a different person.
struct YearInReviewCreditFace: View {
    let name: String
    let image: Image?
    let diameter: CGFloat
    let current: Bool
    @MovieDetailAccessibility private var accessibility

    private var initials: String {
        let words = name.split { !$0.isLetter && !$0.isNumber }
        let first = words.first?.prefix(1) ?? ""
        let last = words.count > 1 ? (words.last?.prefix(1) ?? "") : ""
        return String((String(first) + String(last)).uppercased().prefix(2))
    }

    var body: some View {
        let mint = YearInReviewStoryStyle.mint
        let thick = accessibility.increasedContrast
        let rim = current ? mint : YearInReviewStoryStyle.cream
        ZStack {
            if let image {
                image.resizable().interpolation(.high).scaledToFill()
            } else {
                LinearGradient(colors: [YearInReviewClubInk.petrol, YearInReviewStoryStyle.midnight],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().strokeBorder(rim.opacity(thick ? 1 : 0.40), lineWidth: 1)
                    .padding(diameter * 0.09)
                Text(verbatim: initials)
                    .font(.custom("PlayfairDisplay-Italic", fixedSize: diameter * 0.32))
                    .foregroundStyle(rim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, diameter * 0.1)
            }
        }
        .frame(width: diameter, height: diameter)
        .clipShape(Circle())
        .overlay {
            Circle().strokeBorder(YearInReviewStoryStyle.midnight, lineWidth: current ? 5 : 3)
            Circle().strokeBorder(rim, lineWidth: thick ? 3 : (current ? 2 : 1))
        }
        .shadow(color: .black.opacity(0.42), radius: diameter * 0.05, y: diameter * 0.04)
        .accessibilityHidden(true)
    }
}
