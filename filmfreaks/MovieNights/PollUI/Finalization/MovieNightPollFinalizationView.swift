import Foundation
internal import SwiftUI

struct MovieNightPollFinalizationView: View {
    @MovieNightTheme private var theme
    @StateObject private var model: MovieNightPollFinalizationModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.appRefreshAction) private var refresh
    @Environment(\.timeZone) private var deviceTimeZone
    @State private var showsConfirmation = false
    @State private var showsDiscard = false
    @State private var showsRetire = false
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, movies: MovieStore,
         nights: MovieNightStore, users: UserStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         onClose: @escaping () -> Void, onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightPollFinalizationModel(poll: poll,
            authority: authority, movies: movies, nights: nights, users: users, makeAuthority: makeAuthority,
            now: now))
        self.onClose = onClose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Abstimmungstermin festlegen").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(model.baseline.title).font(.headline)
                Text("Wähle ausdrücklich einen Termin. Auch eine Option hinter Rang 1 darf nach deiner bewussten Entscheidung festgelegt werden.")
                Text("Es entsteht ein festgelegter Filmabend. Die Mitglieder antworten für diesen Abend erneut.")
                    .font(.callout)
                if let plan = model.submission {
                    Text("Unveränderlicher Übernahmeauftrag").font(.headline)
                    Text("Die Terminwahl dieses Auftrags bleibt fest. Eine verbindliche Cloudannahme wird erst nach erfolgreicher Prüfung bestätigt.")
                        .font(.callout)
                    MovieNightPollFinalizationSnapshotView(plan: plan,
                        times: MovieNightPollTimes(plan: plan, deviceTimeZone: deviceTimeZone))
                } else if let comparison = model.comparison {
                    let times = comparison.times(in: deviceTimeZone)
                    let readTime = times.timestamp(model.readAt)
                    Text("Angezeigter gespeicherter Stimmenstand · Ansicht vom \(readTime.text)")
                        .font(.subheadline.bold())
                        .accessibilityLabel("Gespeicherter Stimmenstand. Ansicht vom \(readTime.accessibilityLabel)")
                    if model.nights.useCloud {
                        Text("Zum verbindlichen Festlegen wird die Abstimmung erneut aus iCloud gelesen. Ein ungeklärter Cloudstand kann nicht als fertige Festlegung bestätigt werden.")
                            .font(.callout).foregroundStyle(theme.metadata)
                    }
                    MovieNightPollComparisonView(comparison: comparison, times: times, now: model.now())
                    options(comparison, times: times)
                }
                if model.submission == nil {
                    Button("Stimmenstand neu laden", systemImage: "arrow.clockwise") {
                        Task { await model.refresh(refresh) }
                    }
                    .frame(minHeight: 44).appearanceSecondaryAction(displaySettings)
                    .disabled(model.isSaving || model.isRefreshing || !contextIsCurrent)
                    .accessibilityIdentifier("movieNight.poll.finalize.refresh")
                }
                if let issue = model.availabilityIssue { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.finalize.feedback")
                }
                if case .conflict? = model.outcome {
                    Label("Übernahme pausiert", systemImage: "exclamationmark.triangle").font(.headline)
                    Text("Der gespeicherte Auftrag wird nicht durch eine andere Terminwahl ersetzt. Prüfe den aktuellen Gruppenstand und den entstandenen Filmabend. Fortsetzen prüft ausschließlich denselben Auftrag; widersprüchliche oder entfernte Ziele werden nicht überschrieben oder neu angelegt.")
                        .font(.callout)
                }
                if model.submission != nil, !model.isComplete {
                    Text("Fortsetzen prüft denselben Auftrag mit derselben Ergebnis-ID. Schließen nimmt bereits angenommene Arbeit nicht zurück.")
                        .font(.callout).foregroundStyle(theme.metadata)
                }
                if model.canRetire {
                    Button("Auswahl verwerfen und neu prüfen", role: .destructive) { showsRetire = true }
                        .buttonStyle(.bordered).frame(minHeight: 44)
                        .accessibilityIdentifier("movieNight.poll.finalize.retire")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .appSectionReadableWidth(maximum: 1200).padding(16)
        }
        .accessibilityIdentifier("movieNight.poll.finalize")
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.isComplete ? "Fertig" : "Zur Abstimmung", action: requestClose)
                    .disabled(model.isSaving || model.isRefreshing)
            }
        }
        .confirmationDialog("Gewählten Termin festlegen?", isPresented: $showsConfirmation, titleVisibility: .visible) {
            Button("Diesen Termin festlegen") { Task { await model.save() } }
            Button("Auswahl prüfen", role: .cancel) { model.cancelConfirmation() }
        } message: {
            if let plan = model.submission, let option = plan.selectedDateOption {
                let time = MovieNightPollTimes(plan: plan, deviceTimeZone: deviceTimeZone).label(for: option)
                Text("\(time.text)\nEs entsteht ein festgelegter Filmabend. Die Mitglieder antworten für diesen Abend erneut.")
            }
        }
        .confirmationDialog("Ansicht schließen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Ansicht schließen", role: .destructive, action: onClose)
            Button("Weiter prüfen", role: .cancel) {}
        } message: {
            Text("Die unbestätigte Auswahl wird geschlossen. Bereits angenommene Arbeit bleibt erhalten und kann mit demselben Auftrag fortgesetzt werden.")
        }
        .confirmationDialog("Noch nicht angenommene Auswahl verwerfen?", isPresented: $showsRetire, titleVisibility: .visible) {
            Button("Auswahl verwerfen und neu prüfen", role: .destructive) { Task { await model.retireSelection() } }
            Button("Auftrag behalten", role: .cancel) {}
        } message: {
            Text("Die App prüft zuerst, dass dieser Auftrag noch nicht verbindlich beansprucht wurde. Eine bereits angenommene oder ungeklärte Cloudwahl wird nicht verworfen. Danach musst du den Stimmenstand neu laden und einen Termin erneut ausdrücklich wählen.")
        }
        .interactiveDismissDisabled(model.protectsDismissal)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal, onAttempt: requestClose))
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.protectsDismissal,
            isSaving: model.isSaving || model.isRefreshing, onClose: onClose)
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { onProtectionChange?(false) }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
    }

    private var contextIsCurrent: Bool {
        _ = groups.discovery
        return model.isCurrent
    }

    private func options(_ comparison: MovieNightPollComparison, times: MovieNightPollTimes) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Meine bewusste Terminwahl").font(.title3.bold())
            ForEach(comparison.content.options) { option in
                let time = times.label(for: option)
                VStack(alignment: .leading, spacing: 4) {
                    Button { model.select(option.id) } label: {
                        Label(time.text,
                            systemImage: model.selectedOptionID == option.id ? "checkmark.circle.fill" : "circle")
                            .multilineTextAlignment(.leading).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .movieNightChoiceButton(model.selectedOptionID == option.id, standardTint: displaySettings.tintColor)
                    .disabled(!model.canSelect || option.startDate <= model.now())
                    .accessibilityLabel(time.accessibilityLabel)
                    .accessibilityValue(model.selectedOptionID == option.id ? "Ausgewählt" : "Nicht ausgewählt")
                    .accessibilityIdentifier("movieNight.poll.finalize.option.\(option.id.uuidString)")
                    if option.startDate <= model.now() {
                        Text("Dieser Termin ist inzwischen vergangen und kann nicht als neuer zukünftiger Abend übernommen werden.")
                            .font(.callout).foregroundStyle(theme.metadata)
                    }
                }
            }
        }
    }

    private var actionBar: some View {
        Button {
            if model.isComplete { onClose() }
            else if model.prepareConfirmation() { showsConfirmation = true }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving || model.isRefreshing { ProgressView() }
                Text(model.isComplete ? "Fertig" : model.submission == nil ? "Gewählten Termin prüfen" : "Übernahme prüfen und fortsetzen")
                    .font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings)
        .disabled(!model.isComplete && (!model.canConfirm || !contextIsCurrent))
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
        .accessibilityIdentifier("movieNight.poll.finalize.confirm")
    }

    private func requestClose() {
        guard !model.isSaving, !model.isRefreshing else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
