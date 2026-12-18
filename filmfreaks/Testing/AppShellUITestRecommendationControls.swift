#if DEBUG
internal import SwiftUI

/// Read the published row, including its off-screen cards. No fixture-side
/// ranking or prediction of the shelf is involved.
@MainActor
struct AppShellUITestRecommendationControls: View {
    @ObservedObject var source: AppShellUITestRecommendations
    @ObservedObject var search: MovieSearchViewModel
    @ObservedObject var movies: MovieStore

    var body: some View {
        let row = search.discoveryRows.first { $0.kind == .personalizedRecommendations }
        let ids = row?.shelf.results.map { String($0.id) } ?? []
        HStack(spacing: 4) {
            VStack(spacing: 1) {
                value("order", ids.joined(separator: ","))
                HStack(spacing: 5) {
                    value("subscriptions", String(source.subscriptions))
                    value("requests", String(source.requests))
                    value("details", String(source.details))
                    value("quick", String(source.quick))
                    value("backlog", String(movies.backlogMovies.first?.tmdbId ?? 0))
                    value("held", source.held ? "1" : "0")
                    value("returned", source.returned ? "1" : "0")
                    if AppShellUITestConfiguration.personalRecommendations {
                        let key = MovieDiscoveryShelfKind.popular.rawValue
                        value("popularAnchor", String(search.shelfScrollPositionIDs[key] ?? 0))
                        value("popularSubscriptions", String(source.popularSubscriptions))
                        value("queryEmpty", search.query.isEmpty ? "1" : "0")
                    }
                }
            }
            if source.holdsFirst {
                Button {
                    source.release()
                } label: {
                    Text("Freigeben").font(.system(size: 10))
                        .frame(minWidth: 64, minHeight: 44).contentShape(Rectangle())
                }
                .disabled(!source.held)
                .accessibilityIdentifier("shell.fixture.recommendations.release")
            }
        }
        .frame(maxWidth: .infinity, minHeight: 20)
        .accessibilityElement(children: .contain)
    }

    private func value(_ name: String, _ label: String) -> some View {
        Text(verbatim: label.isEmpty ? "0" : label)
            .font(.system(size: 6)).lineLimit(1)
            .accessibilityLabel(Text(verbatim: label.isEmpty ? "0" : label))
            .accessibilityIdentifier("shell.fixture.recommendations.\(name)")
    }
}

private nonisolated struct AppShellUITestRecommendationsKey: EnvironmentKey {
    static let defaultValue: AppShellUITestRecommendations? = nil
}

extension EnvironmentValues {
    var appShellUITestRecommendations: AppShellUITestRecommendations? {
        get { self[AppShellUITestRecommendationsKey.self] }
        set { self[AppShellUITestRecommendationsKey.self] = newValue }
    }
}

/// The fixture panel is covered by the sheet. Wait for the real local
/// repository request to reach the gate before dismissing the modal.
struct AppShellUITestRecommendationLoadProbe: View {
    @Environment(\.appShellUITestRecommendations) private var source

    var body: some View {
        if let source {
            LoadStatus(source: source)
        }
    }

    private struct LoadStatus: View {
        @ObservedObject var source: AppShellUITestRecommendations
        var body: some View {
            if source.held {
                Text("Lädt").font(.system(size: 6))
                    .allowsHitTesting(false)
                    .accessibilityIdentifier("shell.fixture.recommendations.loading")
            }
        }
    }
}
#endif
