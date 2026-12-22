internal import SwiftUI

/// Only exceptional group maintenance appears here. No labels or movies
/// from the former profile are needed to resume the authorized work.
struct MovieFeedbackCleanupStatus: View {
    @MovieDetailTheme private var theme
    @ObservedObject var lifecycle: MovieFeedbackLifecycle
    let requestHandoff: @MainActor (String, MovieFeedbackPhase) -> Void

    var body: some View {
        if lifecycle.hasFailure || !lifecycle.pending.isEmpty {
            GroupSettingsCardContainer {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Lokale Ausblendungen").font(.headline).foregroundStyle(theme.text)
                    if lifecycle.hasFailure {
                        Text("Die App konnte den lokalen Speicher nicht vollständig prüfen oder bereinigen.")
                            .foregroundStyle(theme.metadata)
                        Button("Speicher erneut prüfen") {
                            Task { await lifecycle.recover() }
                        }
                        .appearanceSecondaryAction()
                        .frame(minHeight: 44)
                    }
                    ForEach(lifecycle.pending.keys.sorted(), id: \.self) { id in
                        if let phase = lifecycle.pending[id] {
                            MovieFeedbackCleanupRow(id: id, phase: phase, lifecycle: lifecycle,
                                                    requestHandoff: requestHandoff)
                                .disabled(lifecycle.busy.contains(id))
                        }
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct MovieFeedbackCleanupRow: View {
    @MovieDetailTheme private var theme
    let id: String
    let phase: MovieFeedbackPhase
    let lifecycle: MovieFeedbackLifecycle
    let requestHandoff: @MainActor (String, MovieFeedbackPhase) -> Void
    @State private var confirming = false
    @State private var verificationFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Gruppenkennung \(id)").font(.subheadline).foregroundStyle(theme.text)
            if phase == .prepared {
                Text("Die Gruppenaktion wurde unterbrochen. Bist du noch Mitglied, prüfe zuerst deinen Zugang. Entferne die Daten nur, wenn du die Gruppe endgültig verlassen oder gelöscht hast.")
                    .foregroundStyle(theme.metadata)
                Button("Zugang prüfen") {
                    Task { verificationFailed = !(await lifecycle.verifyReservation(groupID: id)) }
                }
                .appearanceSecondaryAction()
                .frame(minHeight: 44)
                if verificationFailed {
                    Text("Zugang ungeklärt. Prüfe die Gruppen erneut und versuche es noch einmal.")
                        .foregroundStyle(theme.text)
                }
            } else {
                Text("Der Zugang ist beendet. Die lokale Bereinigung der Ausblendungen steht noch aus.")
                    .foregroundStyle(theme.metadata)
            }
            Button("Lokale Ausblendungen entfernen", role: .destructive) { confirming = true }
                .frame(minHeight: 44)
        }
        .alert("Ausblendungen dieser Gruppe entfernen?", isPresented: $confirming) {
            Button("Entfernen", role: .destructive) { requestHandoff(id, phase) }
            Button("Abbrechen", role: .cancel) {}
        } message: {
            Text("Das löscht die Ausblendungen aller Profile dieser Gruppe auf diesem Gerät. Die Ablage für diese Gruppe bleibt gesperrt. Die anderen Gruppen bleiben unverändert.")
        }
    }
}
