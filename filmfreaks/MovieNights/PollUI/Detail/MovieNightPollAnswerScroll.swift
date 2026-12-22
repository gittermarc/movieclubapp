import Foundation
internal import SwiftUI

/// Centers are measured in content coordinates. Scrolling alone never changes
/// the preference. A taller header or row can move several later answers at once.
private nonisolated struct AnswerCenters: PreferenceKey {
    static var defaultValue: [UUID: CGFloat] { [:] }

    static func reduce(value: inout [UUID: CGFloat], nextValue: () -> [UUID: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { _, latest in latest })
    }
}

extension View {
    func movieNightAnswerCenter(_ id: UUID) -> some View {
        background {
            GeometryReader { proxy in
                Color.clear.preference(key: AnswerCenters.self,
                    value: [id: proxy.frame(in: .named("movieNight.poll.content")).midY])
            }
            .accessibilityHidden(true).allowsHitTesting(false)
        }
    }
}

@MainActor
struct MovieNightPollAnswerScroll: ViewModifier {
    let preferred: UUID?
    @State private var centers: [UUID: CGFloat] = [:]
    @State private var position = ScrollPosition(edge: .top)
    @State private var viewport = Viewport()

    /// Passive geometry. Do not invalidate the editor on each scroll tick.
    @MainActor private final class Viewport {
        var visible = CGRect.zero
    }

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: CGRect.self) { $0.visibleRect } action: { _, visible in
                viewport.visible = visible
            }
            .onPreferenceChange(AnswerCenters.self) { [binding = $centers] values in
                binding.wrappedValue = values
            }
            .onChange(of: centers) { previous, current in
                if let target = Self.target(previous: previous, current: current,
                                            visible: viewport.visible, preferred: preferred) {
                    position.scrollTo(y: target)
                }
            }
    }

    /// Preserve the last visible edited row, otherwise the nearest visible
    /// answer. Never leave the top or seek a row when switching presentations.
    nonisolated static func target(previous: [UUID: CGFloat], current: [UUID: CGFloat],
                                   visible: CGRect, preferred: UUID?) -> CGFloat? {
        guard visible.height > 0, visible.minY > 0, !previous.isEmpty,
              previous.keys == current.keys else { return nil }
        let candidates = previous.filter { $0.value >= visible.minY && $0.value <= visible.maxY }
        let nearest = candidates.min { abs($0.value - visible.midY) < abs($1.value - visible.midY) }
        guard let id = preferred.flatMap({ candidates[$0] == nil ? nil : $0 }) ?? nearest?.key,
              let before = previous[id], let after = current[id],
              abs(after - before) >= 1 else { return nil }
        return max(0, visible.minY + after - before)
    }
}
