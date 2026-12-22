import Foundation
internal import SwiftUI

struct MovieNightRecommendationControls: View {
    @MovieNightTheme private var theme
    @ObservedObject var session: MovieNightRecommendationSession
    let request: MovieNightRecommendationRequest
    let result: MovieNightRecommendationResult?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Für diesen Filmabend", isOn: $session.isEnabled)
                .frame(minHeight: 44)
                .accessibilityHint("Ordnet die sichtbaren Filme nach den Zusagen für diesen Termin. Die Auswahl bleibt erhalten.")
                .accessibilityIdentifier("movieNight.recommendations.toggle")
                .recommendationFootprint(.nightSwitch)
            if session.isEnabled {
                Text(status)
                    .font(.callout)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("movieNight.recommendations.status")
                    .recommendationFootprint(.nightStatus)
            }
        }
    }

    private var status: String {
        if let issue = request.issue { return issue + " Die Reihenfolge bleibt unverändert." }
        guard let result else { return "Zusagen und Bewertungen werden geprüft." }
        let count = result.acceptedCount
        guard count > 0 else {
            return "Für diesen Termin gibt es keine gültigen Zusagen. Die Reihenfolge bleibt unverändert."
        }
        let start = count == 1 ? "1 gültige Zusage." : "\(count) gültige Zusagen."
        let evidence = " Für \(result.coverage) von \(count) gibt es auswertbare Vorlieben."
        let single = result.coverage == 1 ? " Die Einschätzung beruht auf einer einzelnen Perspektive." : ""
        let fallback = result.hasEvidence ? "" : " Keine eindeutige Empfehlung. Die Reihenfolge bleibt unverändert."
        return start + evidence + single + fallback
    }
}

struct MovieNightRecommendationNote: View {
    @MovieNightTheme private var theme
    let id: UUID
    let result: MovieNightRecommendationResult?
    let unknown: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if unknown { Text("Filterangaben ungeprüft") }
            if let reason = result?.reasons[id] {
                Text(reason).accessibilityIdentifier("movieNight.recommendations.reason.\(id.uuidString)")
                    .recommendationFootprint(.nightReason)
            }
        }
        .font(.footnote)
        .foregroundStyle(theme.metadata)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Keep the calculation alive when a list recycles its first row.
struct MovieNightRecommendationBinding: ViewModifier {
    @ObservedObject var session: MovieNightRecommendationSession
    let request: MovieNightRecommendationRequest
    let current: @MainActor @Sendable () -> MovieNightRecommendationRequest

    func body(content: Content) -> some View {
        content
            .onAppear { update() }
            .onChange(of: session.isEnabled ? request.key : nil) { _, _ in update() }
            .onDisappear { session.stop() }
    }

    private func update() {
        if session.isEnabled { session.update(request, current: current) }
    }
}

extension MovieSelectionFilterSession {
    static func forNightPicker() -> MovieSelectionFilterSession {
        #if DEBUG
        if AppShellUITestConfiguration.usesNightRecommendations {
            let clock = AppShellUITestClubData.now
            return MovieSelectionFilterSession(enrichment: MovieSelectionEnrichmentModel(now: { clock }),
                                               now: { clock })
        }
        #endif
        return MovieSelectionFilterSession()
    }
}
