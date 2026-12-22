import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewStoryBackdropView: View {
    let scene: YearInReviewStoryScene
    let style: YearInReviewStoryStyle
    var portrait: Image? = nil
    @MovieDetailAccessibility private var accessibility
    @Environment(\.dynamicTypeSize) private var textSize

    private var light: Color {
        switch scene {
        case .opening: return Color(red: 0.17, green: 0.29, blue: 0.47)
        case .calendar: return Color(red: 0.30, green: 0.13, blue: style.personal ? 0.40 : 0.32)
        case .quiz: return Color(red: 0.44, green: 0.07, blue: 0.11)
        case .genres: return Color(red: 0.05, green: 0.33, blue: 0.35)
        case .award: return Color(red: 0.34, green: 0.21, blue: 0.13)
        case .memory: return Color(red: 0.39, green: 0.08, blue: 0.16)
        case .twin: return Color(red: 0.04, green: 0.31, blue: 0.30)
        case .credits: return Color(red: 0.10, green: 0.37, blue: 0.32)
        case .personalAward: return Color(red: 0.08, green: 0.26, blue: 0.29)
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
                    if let portrait, textSize <= .large, proxy.size.width >= 320 {
                        YearInReviewPrizePortrait(image: portrait, size: proxy.size)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var backdrop: [Color] {
        if !accessibility.increasedContrast {
            switch scene {
            case .quiz: return [YearInReviewClubInk.claret, YearInReviewClubInk.plum]
            case .genres: return [YearInReviewStoryStyle.navy, YearInReviewClubInk.petrol]
            case .award: return [YearInReviewClubInk.amber, YearInReviewClubInk.petrol, YearInReviewClubInk.petrol]
            case .memory: return [YearInReviewClubInk.claret, YearInReviewClubInk.plum, YearInReviewClubInk.plum]
            case .twin: return [YearInReviewClubInk.petrol, YearInReviewStoryStyle.midnight]
            case .credits: return [YearInReviewClubInk.petrol, Color(red: 0.03, green: 0.20, blue: 0.20),
                                   YearInReviewStoryStyle.midnight]
            case .personalAward: return [YearInReviewStoryStyle.navy, YearInReviewClubInk.petrol]
            default: break
            }
        }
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
