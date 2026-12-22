import CoreGraphics
internal import SwiftUI

enum YearInReviewClubInk {
    static let claret = Color(red: 0.28, green: 0.045, blue: 0.078)
    static let plum = Color(red: 0.105, green: 0.042, blue: 0.10)
    static let petrol = Color(red: 0.035, green: 0.15, blue: 0.19)
    static let amber = Color(red: 0.19, green: 0.115, blue: 0.07)
    static let gold = Color(red: 1, green: 0.87, blue: 0.57)
    static let mint = Color(red: 0.62, green: 0.95, blue: 0.85)
}

/// A still from the selected local poster fills the upper part of the stage.
/// Its top recedes behind the perspective and progress controls. Its bottom
/// fades before the score, leaving the title on the uninterrupted dark field.
struct YearInReviewPrizePortrait: View {
    let image: Image
    let size: CGSize

    var body: some View {
        let height = min(size.width * 1.24, max(size.width * 0.52 + 126, size.height * 0.485))
        let top = min(0.43, 116 / max(1, height))
        image
            .resizable()
            .scaledToFill()
            .frame(width: size.width, height: height, alignment: .top)
            .clipped()
            .mask {
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.08), location: 0),
                    .init(color: .black.opacity(0.07), location: top),
                    .init(color: .black, location: top + 0.13),
                    .init(color: .black, location: 0.72),
                    .init(color: .clear, location: 1)
                ], startPoint: .top, endPoint: .bottom)
            }
            .accessibilityHidden(true)
    }
}
