import Foundation
internal import SwiftUI
internal import UIKit

@MainActor
struct MovieNightReminderEditorView: View {
    @ObservedObject var model: MovieNightReminderEditorModel
    var onMount: @MainActor () -> Void = {}
    let onAppear: @MainActor () -> Void
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.locale) private var locale
    @Environment(\.calendar) private var calendar
    @Environment(\.timeZone) private var timeZone

    var body: some View {
        NavigationStack {
            Form {
                Section("Gilt auf diesem Gerät für") {
                    Text(model.profileLabel).fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("movieNight.personalReminder.profile")
                    Text(model.groupLabel).font(.caption).fixedSize(horizontal: false, vertical: true)
                    Text("Ein Gruppen- oder Profilwechsel überträgt diesen Wunsch nicht.").font(.footnote)
                }
                .movieNightRow()
                Section {
                    ForEach(MovieNightReminderLeadTime.allCases, id: \.self) { lead in
                        Button { model.setSelection(lead) } label: {
                            HStack(alignment: .firstTextBaseline, spacing: display.metrics.rowHStackSpacing) {
                                Text(lead.title).fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: display.metrics.rowHStackSpacing)
                                Image(systemName: model.selection == lead ? "checkmark.circle.fill" : "circle")
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .padding(.horizontal, display.metrics.chipHorizontalPadding)
                            .movieNightSelection(model.selection == lead)
                            .contentShape(Rectangle())
                        }
                        .accessibilityValue(model.selection == lead ? "Ausgewählt" : "Nicht ausgewählt")
                        .accessibilityAddTraits(model.selection == lead ? .isSelected : [])
                        .accessibilityIdentifier("movieNight.personalReminder.choice.\(lead.rawValue)")
                        .disabled(model.isSaving || !model.isValid || (lead != .off && model.activationIssue != nil))
                    }
                } header: { Text("Erinnerung auf diesem Gerät") } footer: {
                    Text("Genau eine Vorlaufzeit für diesen persönlichen Abend. Kalenderübernahme, Zusage, Festlegen und Abstimmen schalten keine Erinnerung ein.")
                }
                .movieNightRow()
                Section("Gespeicherter Wunsch und Systemstatus") {
                    Text(model.savedChoice.map { "Gespeicherter Wunsch: \($0.leadTime.title)" } ?? "Noch kein persönlicher Wunsch gespeichert.")
                        .accessibilityIdentifier("movieNight.personalReminder.savedChoice")
                    if let status = model.status {
                        Label(status.title, systemImage: status.systemImage)
                            .accessibilityIdentifier("movieNight.personalReminder.status")
                        Text(status.detail).font(.footnote)
                    }
                    if let choice = model.savedChoice, let term = choice.evidence?.term,
                       let duration = choice.leadTime.duration {
                        Text("Hinweiszeit: \(dateLabel(term.date.addingTimeInterval(-duration)))")
                            .font(.footnote)
                    }
                    if let feedback = model.feedback { Text(feedback).font(.footnote) }
                    if let issue = model.issue { Label(issue, systemImage: "exclamationmark.circle").font(.footnote) }
                    if !model.systemIssues.isEmpty {
                        Text("Letzter gemeinsamer Systemabgleich:").font(.footnote).bold()
                        ForEach(Array(model.systemIssues.enumerated()), id: \.offset) { _, issue in
                            Label(issue, systemImage: "exclamationmark.circle").font(.footnote)
                        }
                    }
                    Button("Systemstatus erneut prüfen") { Task { await model.retrySystem() } }
                        .frame(minHeight: 44)
                        .disabled(model.isCheckingPermission || !model.isValid)
                        .accessibilityIdentifier("movieNight.personalReminder.retry")
                }
                .movieNightRow()
                permissionSection.movieNightRow()
                Section("So folgt dein Wunsch dem Abend") {
                    Text("Bei Terminänderungen folgt er dem neuen Zeitpunkt, sobald der Abend wieder geplant oder festgelegt ist. Eine offene eigene Teilnahme bleibt offen.")
                    Text("Deine aktuelle Absage pausiert. Absage oder Abschluss des Abends, Entfernen und bestätigter Mitglieds- oder Zugriffsverlust beenden die passende Wahl. Wiederöffnen schaltet sie nicht ungefragt ein.")
                    Text("Kalenderkopie und App-Mitteilung haben eigene Zustände. Eine Erinnerung zu ändern oder auszuschalten löscht keinen externen Kalendereintrag. Spätere Filmabendänderungen aktualisieren deine Kalenderkopie nicht automatisch.")
                }.font(.footnote).movieNightRow()
                Section("Wenn die App geschlossen ist") {
                    Text("Bereits beim System hinterlegte Hinweise können ohne geöffnete App erscheinen. Änderungen anderer Geräte werden erst berücksichtigt, wenn diese App den aktuellen Stand erhalten hat. Eine Zustellung ist nicht garantiert.")
                }.font(.footnote).movieNightRow()
            }
            .movieNightList(display)
            .fontDesign(display.preferredFontDesign)
            .navigationTitle("Persönliche Erinnerung")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen") { model.cancel() }.disabled(model.isSaving)
                        .accessibilityIdentifier("movieNight.personalReminder.close")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { Task { await model.save() } }
                        .disabled(model.isSaving || !model.isValid || (model.selection != .off && model.activationIssue != nil))
                        .accessibilityIdentifier("movieNight.personalReminder.save")
                }
            }
            .background(MovieNightReminderMountProbe(didMount: onMount).frame(width: 0, height: 0).accessibilityHidden(true))
        }
        .interactiveDismissDisabled(model.isDirty || model.isSaving)
        .alert("Ungespeicherte Auswahl verwerfen?", isPresented: $model.showsDiscardConfirmation) {
            Button("Auswahl verwerfen und schließen", role: .destructive) { model.discardAndClose() }
            Button("Weiter bearbeiten", role: .cancel) { model.keepEditing() }
        } message: { Text("Deine zuletzt dauerhaft gespeicherte Wahl bleibt erhalten.") }
        .onAppear { onAppear() }
        .task { await model.refreshSettings() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.refreshSettings() } }
        }
    }

    private var permissionSection: some View {
        Section("Mitteilungsberechtigung") {
            switch model.permissionState {
            case .known(.notDetermined):
                Text("Eine Freigabe wurde noch nicht erteilt. Nur diese Aktion öffnet die Systemanfrage.")
                Button("Mitteilungen erlauben") { Task { await model.requestPermission() } }
                    .frame(minHeight: 44).disabled(model.isCheckingPermission || !model.isValid)
                    .accessibilityIdentifier("movieNight.personalReminder.permission")
            case .known(.denied):
                Text("Mitteilungen sind verweigert. Dein Wunsch bleibt gespeichert. Du kannst die Erlaubnis in den Systemeinstellungen ändern.")
                Button("Systemeinstellungen öffnen") { model.openSettings() }
                    .frame(minHeight: 44).disabled(!model.isValid)
                    .accessibilityIdentifier("movieNight.personalReminder.settings")
            case .known(.provisional), .known(.ephemeral):
                Text("Mitteilungen sind vorläufig erlaubt. Hinweise können leise erscheinen; ein lauter Hinweis ist nicht zugesichert.")
                Button("Systemeinstellungen öffnen") { model.openSettings() }
                    .frame(minHeight: 44).disabled(!model.isValid)
            case .known(.authorized):
                Text("Mitteilungen sind erlaubt. Das ist noch kein Beleg für einen hinterlegten Hinweis oder eine spätere Zustellung.")
            case .notRead:
                Text("Die tatsächlichen Einstellungen werden geprüft.")
            case .failed(let detail):
                Label("Die tatsächlichen Einstellungen sind gerade nicht lesbar. \(detail)", systemImage: "exclamationmark.circle")
            }
            if let issue = model.activationIssue { Text(issue).font(.footnote) }
        }
    }

    private func dateLabel(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale; formatter.calendar = calendar; formatter.timeZone = timeZone
        formatter.dateStyle = .medium; formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

/// Marks native mounting without publishing during SwiftUI body construction.
@MainActor
private struct MovieNightReminderMountProbe: UIViewControllerRepresentable {
    let didMount: @MainActor () -> Void
    func makeUIViewController(context: Context) -> UIViewController {
        didMount()
        let controller = UIViewController()
        controller.view.backgroundColor = .clear
        return controller
    }
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
}
