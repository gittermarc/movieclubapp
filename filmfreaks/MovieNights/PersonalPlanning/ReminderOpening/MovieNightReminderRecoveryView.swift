internal import SwiftUI

/// Recovery from a rejected opening, separate from reminder preference UI.
@MainActor
struct MovieNightReminderRecoveryView: View {
    @MovieNightTheme private var theme
    @MovieDetailAccessibility private var accessibility
    let groupIsSelected: Bool
    let choose: () -> Void
    let reopen: () -> Void
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Persönliche Erinnerung öffnen")
                .font(.headline)
                .foregroundStyle(theme.text)
            Text("Wähle die zugehörige Gruppe und das Profil. Danach kannst du das Öffnen erneut starten.")
                .font(.footnote)
                .foregroundStyle(theme.metadata)
            ViewThatFits(in: .horizontal) {
                HStack { actions }
                VStack(alignment: .leading) { actions }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if let surface = theme.palette {
                surface.header
            } else if accessibility.reduceTransparency {
                Color(.systemBackground)
            } else {
                Rectangle().fill(.regularMaterial)
            }
        }
        .overlay(alignment: .top) {
            if let surface = theme.palette {
                Rectangle().fill(surface.separator).frame(height: theme.highContrast ? 2 : 1)
                    .allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .accessibilityIdentifier("reminder.opening.recovery")
    }

    @ViewBuilder private var actions: some View {
        Button(groupIsSelected ? "Profil wählen" : "Gruppe wählen", action: choose)
            .frame(minHeight: 44)
        Button("Erneut öffnen", action: reopen)
            .frame(minHeight: 44)
        Button("Schließen", role: .cancel, action: cancel)
            .frame(minHeight: 44)
    }
}
