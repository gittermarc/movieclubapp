import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewStoryBackdropView: View {
    let scene: YearInReviewStoryScene
    let style: YearInReviewStoryStyle
    @MovieDetailAccessibility private var accessibility

    private var light: Color {
        switch scene {
        case .opening: return Color(red: 0.17, green: 0.29, blue: 0.47)
        case .calendar: return Color(red: 0.30, green: 0.13, blue: style.personal ? 0.40 : 0.32)
        case .finale: return Color(red: 0.16, green: 0.24, blue: 0.35)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: backdrop, startPoint: .top, endPoint: .bottom)
            if !accessibility.increasedContrast && !accessibility.reduceTransparency {
                GeometryReader { proxy in
                    let radius = min(proxy.size.width, proxy.size.height) * 1.08
                    RadialGradient(colors: [light, .clear], center: .center, startRadius: 0, endRadius: radius)
                    if scene == .opening {
                        YearInReviewStoryRays()
                            .fill(RadialGradient(colors: [.white.opacity(0.09), .clear], center: .center,
                                                 startRadius: 0, endRadius: radius))
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var backdrop: [Color] {
        if scene == .calendar && !accessibility.increasedContrast {
            return [Color(red: 0.10, green: 0.09, blue: 0.22),
                    Color(red: 0.23, green: 0.09, blue: 0.23),
                    Color(red: 0.35, green: 0.12, blue: 0.24)]
        }
        return [YearInReviewStoryStyle.navy, YearInReviewStoryStyle.midnight]
    }
}

private nonisolated struct YearInReviewStoryRays: Shape {
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = max(rect.width, rect.height)
        let stride = CGFloat.pi / 10
        var path = Path()
        for index in 0..<20 {
            let start = CGFloat(index) * stride
            let end = start + stride * 0.5
            path.move(to: center)
            path.addLine(to: CGPoint(x: center.x + cos(start) * radius, y: center.y + sin(start) * radius))
            path.addLine(to: CGPoint(x: center.x + cos(end) * radius, y: center.y + sin(end) * radius))
            path.closeSubpath()
        }
        return path
    }
}
