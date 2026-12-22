import Foundation
internal import SwiftUI

struct MovieNightFilmPollFinalizationView: View {
    @MovieNightTheme private var theme
    @StateObject var model: MovieNightFilmPollFinalizationModel
    @EnvironmentObject var displaySettings: DisplaySettings
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.appRefreshAction) private var refresh
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @State private var showsConfirmation = false
    @State private var showsReapplication = false
    @State private var showsClose = false
    @State private var showsRetire = false
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, movies: MovieStore,
         nights: MovieNightStore, users: UserStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         onClose: @escaping () -> Void, onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightFilmPollFinalizationModel(poll: poll,
            authority: authority, movies: movies, nights: nights, users: users, makeAuthority: makeAuthority,
            now: now))
        self.onClose = onClose; self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Film für den Abend festlegen").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(model.baseline.title).font(.headline)
                if let plan = model.submission {
                    MovieNightFilmPollResultSnapshotView(plan: plan, event: model.currentEvent,
                        phase: recordPhase, resolved: model.isResolved)
                    Text("Fortsetzen verwendet denselben Film und dieselbe Auswahlmethode. Ein Los wird bei Wiederaufnahme nicht erneut gezogen.")
                        .font(.callout)
                    if !model.isResolved {
                        Button("Aktuellen Zielabend prüfen und erneut zulassen") {
                            if model.prepareReapplication() { showsReapplication = true }
                        }
                        .frame(minHeight: 44).appearanceSecondaryAction(displaySettings)
                        .disabled(model.isSaving || model.issue != nil)
                        .accessibilityIdentifier("movieNight.filmPoll.finalize.reapply")
                    }
                    if model.canRetire {
                        Button("Noch nicht beanspruchte Auswahl verwerfen", role: .destructive) { showsRetire = true }
                            .buttonStyle(.bordered).frame(minHeight: 44)
                            .accessibilityIdentifier("movieNight.filmPoll.finalize.retire")
                    }
                } else {
                    selection
                    Button("Aktuellen Stand prüfen", systemImage: "arrow.clockwise") {
                        model.reviewLatest()
                    }.appearanceSecondaryAction(displaySettings).frame(minHeight: 44)
                        .disabled(model.isSaving || model.isRefreshing || model.isSpinning || !contextIsCurrent)
                    Button("Stimmenstand synchronisieren", systemImage: "arrow.clockwise") {
                        Task { await model.refresh(refresh) }
                    }.frame(minHeight: 44)
                        .disabled(model.isSaving || model.isRefreshing || model.isSpinning || !contextIsCurrent)
                }
                if let issue = model.issue { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).accessibilityIdentifier("movieNight.filmPoll.finalize.feedback")
                }
                Text("Der Termin, Teilnahmeantworten und eine gültige ausdrückliche Festlegung bleiben erhalten.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }.fixedSize(horizontal: false, vertical: true)
                .appSectionReadableWidth(maximum: 900).padding(16)
        }
        .accessibilityIdentifier("movieNight.filmPoll.finalize")
        .safeAreaInset(edge: .bottom, spacing: 0) { actionBar }
        .navigationTitle("Film übernehmen").navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Zur Abstimmung", action: requestClose).disabled(model.isSaving || model.isRefreshing)
            }
        }
        .confirmationDialog("Diesen Film im bestehenden Abend festlegen?", isPresented: $showsConfirmation, titleVisibility: .visible) {
            Button("Diesen Film festlegen") { Task { await model.save() } }
            Button("Auswahl prüfen", role: .cancel) { model.cancelConfirmation() }
        } message: { Text(confirmationText) }
        .confirmationDialog("Dasselbe Ergebnis erneut anwenden?", isPresented: $showsReapplication, titleVisibility: .visible) {
            Button("Diesen Film erneut festlegen") { Task { await model.reapply() } }
            Button("Weiter prüfen", role: .cancel) {}
        } message: { Text(reapplicationText) }
        .confirmationDialog("Ansicht schließen?", isPresented: $showsClose, titleVisibility: .visible) {
            Button("Ansicht schließen", role: .destructive, action: onClose)
            Button("Weiter prüfen", role: .cancel) {}
        } message: {
            Text("Eine unbestätigte Auswahl wird geschlossen. Bereits angenommene Arbeit bleibt mit demselben Film erhalten.")
        }
        .confirmationDialog("Noch nicht beanspruchte Auswahl verwerfen?", isPresented: $showsRetire, titleVisibility: .visible) {
            Button("Auswahl verwerfen", role: .destructive) { Task { await model.retireSelection() } }
            Button("Auftrag behalten", role: .cancel) {}
        } message: {
            Text("Die App prüft zuerst, dass noch kein verbindlicher Cloudclaim besteht. Ein ungeklärter oder angenommener Claim bleibt erhalten. Danach ist eine neue bewusste Prüfung erforderlich.")
        }
        .interactiveDismissDisabled(model.protectsDismissal)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal, onAttempt: requestClose))
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.protectsDismissal,
            isSaving: model.isSaving || model.isRefreshing, onClose: onClose)
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { model.stopAnimation(); onProtectionChange?(false) }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
    }

    private var contextIsCurrent: Bool { _ = groups.discovery; return model.isCurrent }
    private var recordPhase: MovieNightPollFinalizationRecord.Phase? {
        model.nights.pollFinalizations.first { !$0.isRetired && $0.plan == model.submission }?.phase
    }
    private var confirmationText: String {
        guard let movie = model.selectedMovie, let plan = model.submission,
              let decision = plan.filmDecision else { return "Prüfe Film und Zielabend erneut." }
        let previous = decision.eventBaseline.suggestedMovie.map(MovieNightFilmPollComparison.movieLabel) ?? "kein Film vorgeschlagen"
        let counts = decision.evaluation.options.filter(\.isSelectable)
        let selectedVotes = counts.first { $0.option.id == plan.selectedOptionID }?.votes ?? 0
        let leaders = Set(decision.evaluation.leadingSelectableOptionIDs)
        let summary = selectedVotes == 0 ? "Keine Favoritenstimmen für verfügbare Filme · ausdrücklicher Losentscheid"
            : leaders.count > 1 ? "Gleichstand unter \(leaders.count) Filmen · jeweils \(selectedVotes) Stimmen"
            : "Eindeutige Führung · \(selectedVotes) Stimmen"
        return "Film: \(MovieNightFilmPollComparison.movieLabel(movie))\nZielabend: \(decision.eventBaseline.proposedStart.formatted(date: .complete, time: .shortened))\nBisher: \(previous)\n\(decision.method.title)\n\(summary)\n\(decision.evaluation.respondedMemberIDs.count) geantwortet · \(decision.evaluation.openMemberIDs.count) offen."
    }
    private var reapplicationText: String {
        guard let event = model.reapplyBaseline, let movie = model.selectedMovie else { return "Prüfe den aktuellen Zielabend erneut." }
        let previous = event.suggestedMovie.map(MovieNightFilmPollComparison.movieLabel) ?? "kein Film vorgeschlagen"
        return "Zielabend: \(event.proposedStart.formatted(date: .complete, time: .shortened))\nAktueller Film: \(previous)\nFestgehaltenes Ergebnis: \(MovieNightFilmPollComparison.movieLabel(movie))\nNur dieser Abend und dieser Film werden erneut geprüft. Eine weitere Änderung während der Prüfung führt erneut zum Konflikt."
    }
    private var actionBar: some View {
        Button {
            if model.isResolved { onClose() }
            else if model.prepareConfirmation() { showsConfirmation = true }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving || model.isRefreshing { ProgressView() }
                Text(model.isResolved ? "Fertig" : model.submission == nil ? "Auswahl und Zielabend prüfen" : "Denselben Auftrag fortsetzen")
                    .font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }.appearancePrimaryAction(displaySettings)
            .disabled(!model.isResolved && (!model.canConfirm || !contextIsCurrent))
            .padding(.horizontal, 16).padding(.vertical, 8)
            .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
            .accessibilityIdentifier("movieNight.filmPoll.finalize.confirm")
    }
    private func requestClose() {
        guard !model.isSaving, !model.isRefreshing else { return }
        if model.protectsDismissal { showsClose = true } else { onClose() }
    }
}
