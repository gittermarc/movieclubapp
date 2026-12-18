internal import SwiftUI

/// No identifiers, titles or profile data. The layout tests render one
/// candidate per host and compare siblings in that host's coordinate space.
nonisolated enum MovieRecommendationPart: Hashable, Sendable {
    case host
    case refresh, club, personal, variety, privacy
    case searchDetail, searchReason, searchEvidence, evidenceLine(Int), searchBacklog, searchMenu
    case detailOpen, detailTitle, detailMenu, detailBacklog
    case undo, retry, reload, openSettings, restore, settingsRetry, settingsTitle
    case filterSort, displayStyle, heading, movieLink, rate, compactWhy, backlogReason
    case nightSwitch, nightStatus, nightReason, candidate, remove
}

extension View {
    func recommendationFootprint(_ part: MovieRecommendationPart) -> some View {
        #if DEBUG && targetEnvironment(simulator)
        background { MovieRecommendationProbeField(part: part) }
        #else
        self
        #endif
    }
}

#if DEBUG && targetEnvironment(simulator)
typealias MovieRecommendationProbe = @MainActor @Sendable (MovieRecommendationPart, CGRect) -> Void

private nonisolated struct MovieRecommendationProbeKey: EnvironmentKey {
    static let defaultValue: MovieRecommendationProbe? = nil
}

extension EnvironmentValues {
    var movieRecommendationProbe: MovieRecommendationProbe? {
        get { self[MovieRecommendationProbeKey.self] }
        set { self[MovieRecommendationProbeKey.self] = newValue }
    }
}

/// No geometry reader without explicit injection, including regular Debug
/// launches. The measuring surface never participates in input or VoiceOver.
private struct MovieRecommendationProbeField: View {
    let part: MovieRecommendationPart
    @Environment(\.movieRecommendationProbe) private var probe

    var body: some View {
        if let probe {
            Color.clear
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                    probe(part, frame)
                }
        }
    }
}
#endif
