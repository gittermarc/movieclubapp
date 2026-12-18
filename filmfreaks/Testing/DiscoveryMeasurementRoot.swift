#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// The row does not exist until the explicit open. Only a verified,
/// finished publication is mounted, with the production shelf and buttons.
@MainActor
struct DiscoveryMeasurementRoot: View {
    @StateObject private var session = DiscoveryMeasurementSession()

    var body: some View {
        VStack {
            Text(verbatim: session.phase)
                .accessibilityIdentifier("discovery.measure.phase")
            if !session.problem.isEmpty {
                Text(verbatim: session.problem)
                    .accessibilityIdentifier("discovery.measure.error")
            } else if session.phase == "ready" {
                Button("Entdecken öffnen", action: session.open)
                    .accessibilityIdentifier("discovery.measure.open")
            } else if session.phase == "visible", let run = session.run,
                      let row = run.model.discoveryRows.first {
                ScrollView {
                    MovieSearchDiscoveryShelfView(state: row, onRefresh: { _ in session.unexpected() },
                        clubCards: run.model.clubCards, onToggleMode: { _ in session.unexpected() },
                        onSelectPerspective: { _, _ in session.unexpected() },
                        cardContent: { item in card(item, run: run) })
                }
                .environmentObject(run.settings)
            } else if session.phase == "complete" {
                Text("Messung bestätigt")
                    .accessibilityLabel(Text(verbatim: session.report))
                    .accessibilityIdentifier("discovery.measure.metrics")
                if session.permitsReturn {
                    Button("Reihe verlassen", action: session.leave)
                        .accessibilityIdentifier("discovery.measure.leave")
                }
            }
        }
        .environment(\.locale, Locale(identifier: "de_DE"))
        .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
        .environment(\.dynamicTypeSize, .large)
        .task { await session.start() }
    }

    private func card(_ item: MovieSearchDiscoveryItem, run: DiscoveryMeasurementRun) -> some View {
        let collection = run.collection
        let context = collection.actionContext
        let result = item.result
        return MovieSearchDiscoveryCardView(result: result,
            isInWatched: collection.watched.contains { MovieDiscoveryMembershipResolver.matches(result, movie: $0) },
            isInBacklog: collection.backlog.contains { MovieDiscoveryMembershipResolver.matches(result, movie: $0) },
            onOpenDetail: { session.tapped(item, in: context) },
            onAddToWatched: session.unexpected, onAddToBacklog: session.unexpected,
            explanation: item.explanation, onMoreLikeThis: session.unexpected, onHide: session.unexpected)
    }
}
#endif
