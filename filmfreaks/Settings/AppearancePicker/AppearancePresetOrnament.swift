internal import SwiftUI
import Foundation

/// The two small ornaments from the approved cards. They convey no state.
struct AppearancePresetOrnament: View {
    let style: AppearanceSurfaceStyle
    let color: Color

    var body: some View {
        Group {
            switch style {
            case .redCarpet:
                PremiereDiamond().stroke(color, lineWidth: 1.15)
                    .frame(width: 50, height: 19)
            case .driveIn:
                DriveInStar().fill(color)
                    .frame(width: 48, height: 23)
            case .standard:
                Circle().fill(color).frame(width: 14, height: 14)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

private struct PremiereDiamond: Shape {
    func path(in rect: CGRect) -> Path {
        let x = rect.midX
        let y = rect.midY
        var path = Path()
        for radius in [CGFloat(4.5), 9] {
            path.move(to: CGPoint(x: x, y: y - radius))
            path.addLine(to: CGPoint(x: x + radius, y: y))
            path.addLine(to: CGPoint(x: x, y: y + radius))
            path.addLine(to: CGPoint(x: x - radius, y: y))
            path.closeSubpath()
        }
        for offset in [CGFloat(-4), 0, 4] {
            let gap = 9 - abs(offset)
            let inset = abs(offset) * 1.4
            path.move(to: CGPoint(x: rect.minX + inset, y: y + offset))
            path.addLine(to: CGPoint(x: x - gap, y: y + offset))
            path.move(to: CGPoint(x: x + gap, y: y + offset))
            path.addLine(to: CGPoint(x: rect.maxX - inset, y: y + offset))
        }
        return path
    }
}

private struct DriveInStar: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.maxX - 12, y: rect.midY)
        for index in 0..<12 {
            let angle = CGFloat(index) * .pi / 6 - .pi / 2
            let radius: CGFloat = index.isMultiple(of: 2) ? 11 : 3.8
            let point = CGPoint(x: center.x + cos(angle) * radius,
                                y: center.y + sin(angle) * radius)
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        for index in 0..<3 {
            let y = center.y + CGFloat(index - 1) * 5
            path.move(to: CGPoint(x: CGFloat(index * 5), y: y))
            path.addLine(to: CGPoint(x: center.x - 10, y: y - 1.2))
            path.addLine(to: CGPoint(x: center.x - 12, y: y + 1.2))
            path.closeSubpath()
        }
        return path
    }
}
