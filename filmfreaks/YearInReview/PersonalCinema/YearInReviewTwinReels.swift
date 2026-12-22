import CoreGraphics
import Foundation
internal import SwiftUI

/// Two film reels share a small arc. They carry no initials or percentages,
/// so ambiguous and named peers have exactly the same visual treatment.
struct YearInReviewTwinReels: View {
    let width: CGFloat
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let diameter = width * 0.55
        ZStack {
            disc(YearInReviewStoryStyle.cream, diameter: diameter)
                .offset(x: -width * 0.205, y: -width * 0.03)
            disc(YearInReviewStoryStyle.mint, diameter: diameter)
                .rotationEffect(.degrees(34))
                .offset(x: width * 0.205, y: width * 0.03)
        }
        .frame(width: width, height: diameter + width * 0.11)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func disc(_ color: Color, diameter: CGFloat) -> some View {
        let solid = accessibility.increasedContrast || accessibility.reduceTransparency
        let rim = [color, color.opacity(0.55), color, color.opacity(0.72), color]
        return ZStack {
            Circle().fill(YearInReviewClubInk.petrol)
            Circle().strokeBorder(color, lineWidth: diameter * 0.014)
            YearInReviewReelPlate()
                .fill(LinearGradient(colors: solid ? [color, color] : rim,
                                     startPoint: .topLeading, endPoint: .bottomTrailing),
                      style: FillStyle(eoFill: true))
                .padding(diameter * 0.037)
            Circle().strokeBorder(YearInReviewClubInk.petrol, lineWidth: diameter * 0.012)
                .frame(width: diameter * 0.26, height: diameter * 0.26)
        }
        .frame(width: diameter, height: diameter)
        .shadow(color: .black.opacity(solid ? 0 : 0.40), radius: diameter * 0.055, y: diameter * 0.05)
    }
}

private nonisolated struct YearInReviewReelPlate: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let radius = side * 0.111
        var path = Path()
        path.addEllipse(in: rect)
        path.addEllipse(in: rect.insetBy(dx: side * 0.44, dy: side * 0.44))
        for index in 0..<6 {
            let angle = CGFloat(index) * .pi / 3
            let x = rect.midX + cos(angle) * side * 0.305
            let y = rect.midY + sin(angle) * side * 0.305
            path.addEllipse(in: CGRect(x: x - radius, y: y - radius,
                                       width: 2 * radius, height: 2 * radius))
        }
        return path
    }
}
