internal import SwiftUI

struct StatsActorsStatusView: View {
    let value: StatsActorsPresentation
    let onApplyOrder: () -> Void
    @MovieDetailAccessibility private var accessibility

    @MovieDetailTheme private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 8) {
                if value.phase == .loading {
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
                    .accessibilityIdentifier("stats.actors.state")
                    .accessibilityValue(value.phase.rawValue)
            }
            if value.hasPendingOrder {
                Button("Sortierung aktualisieren", action: onApplyOrder)
                    .font(.caption.weight(.semibold))
                    .frame(minHeight: 44)
                    .appearanceSecondaryAction()
                    .accessibilityIdentifier("stats.actors.applyOrder")
            }
        }
    }

    private var message: String {
        if value.hasPendingOrder { return "Neue Darstellersortierung verfügbar." }
        switch value.phase {
        case .local: return "Darsteller aus euren gesehenen Filmen."
        case .loading: return "Statistik verfügbar · Darsteller werden optional ergänzt."
        case .complete: return "Nach Häufigkeit · Gleichstände nach Popularität."
        case .unavailable: return "Darsteller verfügbar · Zusatzdaten derzeit unvollständig."
        }
    }
}
