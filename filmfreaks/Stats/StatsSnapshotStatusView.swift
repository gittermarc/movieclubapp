internal import SwiftUI

struct StatsSnapshotStatusView: View {
    let phase: StatsSnapshotPhase
    @MovieDetailAccessibility private var accessibility

    @MovieDetailTheme private var theme

    var body: some View {
        HStack(spacing: 8) {
            if phase == .calculating {
                if accessibility.reduceMotion {
                    Image(systemName: "hourglass").accessibilityHidden(true)
                } else {
                    ProgressView().accessibilityHidden(true)
                }
            }
            Text(message)
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("stats.snapshot.state")
                .accessibilityValue(phase.rawValue)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var message: String {
        switch phase {
        case .calculating: return "Lokale Statistik wird berechnet."
        case .available: return "Statistik aus eurer Sammlung verfügbar."
        case .empty: return "Keine gesehenen Filme im ausgewählten Zeitraum/Ort."
        }
    }
}
