import Foundation
internal import SwiftUI

struct MovieNightPollFinalizationView: View {
    @ObservedObject var model: MovieNightPollFinalizationModel
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?
    @MovieNightTheme private var theme
    @EnvironmentObject private var display: DisplaySettings
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.appRefreshAction) private var refresh
    @Environment(\.timeZone) private var deviceTimeZone
    @State private var reviewedID: UUID?
    @State private var sendingID: UUID?
    @State private var showsDiscard = false
    @State private var showsRetire = false
    @State private var selectionFeedback = false

    var body: some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 0).id("decision.start").accessibilityHidden(true)
                    if let plan = model.submission {
                        MovieNightPollDecisionPreview(plan: plan,
                            times: MovieNightPollTimes(plan: plan, deviceTimeZone: deviceTimeZone),
                            reviewing: reviewID != nil, complete: model.isComplete, resuming: model.isResuming)
                        notices
                        if reviewID == nil && model.canRetire {
                            Button("Auswahl verwerfen und neu prüfen", role: .destructive) { showsRetire = true }
                                .appearanceSecondaryAction(display).frame(minHeight: 44)
                                .accessibilityIdentifier("movieNight.poll.finalize.retire")
                        }
                    } else if model.isComplete {
                        Text("Die Abstimmung wurde inzwischen ausgewertet. Öffne das Ergebnis in der Abstimmung.")
                    } else {
                        comparison
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .appSectionReadableWidth(maximum: 760).padding(16)
                .coordinateSpace(name: "movieNight.poll.content")
            }
            .modifier(MovieNightPollAnswerScroll(preferred: model.selectedOptionID))
            .accessibilityIdentifier("movieNight.poll.finalize")
            .onChange(of: model.submission?.operationID) { previous, current in
                if current != reviewedID { reviewedID = nil }
                if previous != nil, current == nil, !model.requiresReview, let selected = model.selectedOptionID {
                    reader.scrollTo(selected, anchor: .center)
                } else {
                    reader.scrollTo("decision.start", anchor: .top)
                }
            }
            .onChange(of: model.requiresReview) { _, needed in
                if needed { reader.scrollTo("decision.start", anchor: .top) }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            MovieNightPollDecisionBar(model: model, reviewID: reviewID,
                busy: busy, contextIsCurrent: contextIsCurrent,
                review: prepare, submit: submit, close: requestClose)
        }
        .navigationTitle("Termin festlegen").navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                if reviewID != nil {
                    Button("Abbrechen", action: cancel).disabled(busy)
                        .accessibilityIdentifier("movieNight.poll.finalize.cancel")
                } else {
                    Button(model.isComplete ? "Fertig" : "Zur Abstimmung", action: requestClose)
                        .disabled(busy).accessibilityIdentifier("movieNight.poll.finalize.close")
                }
            }
        }
        .confirmationDialog("Ansicht schließen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Ansicht schließen", role: .destructive) { if !busy { onClose() } }
            Button("Weiter prüfen", role: .cancel) {}
        } message: {
            Text("Du verlässt die Auswahl. Bereits angenommene Arbeit bleibt erhalten und kann mit demselben Auftrag fortgesetzt werden.")
        }
        .confirmationDialog("Noch nicht angenommene Auswahl verwerfen?", isPresented: $showsRetire, titleVisibility: .visible) {
            Button("Auswahl verwerfen und neu prüfen", role: .destructive) { Task { await model.retireSelection() } }
            Button("Auftrag behalten", role: .cancel) {}
        } message: {
            Text("Die App prüft zuerst, ob der Termin bereits verbindlich gewählt wurde. Bei ungeklärtem Stand bleibt der Auftrag erhalten. Nach dem Verwerfen musst du den Stimmenstand neu laden und erneut wählen.")
        }
        .interactiveDismissDisabled(model.protectsDismissal || busy)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal || busy, onAttempt: requestClose))
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.protectsDismissal,
            isSaving: busy, onClose: onClose)
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { onProtectionChange?(false) }
        .sensoryFeedback(.selection, trigger: selectionFeedback)
        .fontDesign(display.preferredFontDesign)
        .movieNightPage(display)
    }

    @ViewBuilder private var comparison: some View {
        Text("Welcher Abend passt?").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("movieNight.poll.finalize.question")
        Text(model.baseline.title).font(.headline)
        Text("Wähle einen Termin für die Runde. Die Mitglieder sagen später einzeln zu.")
            .font(.callout).foregroundStyle(theme.metadata)
        notices
        if let comparison = model.comparison {
            let times = comparison.times(in: deviceTimeZone)
            if model.requiresReview { reload }
            MovieNightPollComparisonView(comparison: comparison, times: times, now: model.now(),
                selectedOptionID: model.selectedOptionID, canSelect: model.canSelect && contextIsCurrent,
                choose: choose)
            let stamp = times.timestamp(model.readAt)
            Text("Gespeicherte Stimmen · Stand vom \(stamp.text)").font(.footnote).foregroundStyle(theme.metadata)
                .accessibilityLabel("Gespeicherte Stimmen. Stand vom \(stamp.accessibilityLabel)")
        }
        if !model.requiresReview || model.comparison == nil { reload }
    }

    private var reload: some View {
        Button("Stimmenstand neu laden", systemImage: "arrow.clockwise") {
            Task { await model.refresh(refresh) }
        }
        .appearanceSecondaryAction(display).frame(minHeight: 44)
        .disabled(busy || !model.canRefresh)
        .accessibilityIdentifier("movieNight.poll.finalize.refresh")
    }

    @ViewBuilder private var notices: some View {
        if let sync = model.syncMessage {
            Text(sync).font(.callout.weight(.medium)).accessibilityIdentifier("movieNight.poll.finalize.sync")
        }
        if !model.isComplete {
            if let issue = model.availabilityIssue { Text(issue).font(.callout.bold()) }
            if let message = model.message {
                Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.finalize.feedback")
            }
            if case .conflict? = model.outcome, model.submission != nil {
                Label("Übernahme pausiert", systemImage: "exclamationmark.triangle").font(.headline)
                Text("Prüfe den Gruppenstand und den entstandenen Filmabend. Widersprüchliche oder entfernte Ziele werden nicht überschrieben oder neu angelegt.").font(.callout)
            }
            if model.nights.useCloud && !model.isResuming {
                Text("Beim Festlegen wird der Stand in iCloud erneut geprüft. Später eingehende Stimmen können fehlen.")
                    .font(.footnote).foregroundStyle(theme.metadata)
            }
        }
    }

    private var reviewID: UUID? {
        guard let reviewedID, model.submission?.operationID == reviewedID, !model.isComplete else { return nil }
        return reviewedID
    }

    private var contextIsCurrent: Bool {
        _ = groups.discovery
        return model.isCurrent
    }

    private var busy: Bool { sendingID != nil || model.isSaving || model.isRefreshing }

    private func choose(_ id: UUID) {
        guard !busy, model.selectedOptionID != id else { return }
        model.select(id)
        if model.selectedOptionID == id { selectionFeedback.toggle() }
    }

    private func prepare() {
        guard !busy, reviewID == nil, model.prepareConfirmation() else { return }
        reviewedID = model.submission?.operationID
    }

    private func cancel() {
        guard !busy else { return }
        model.cancelConfirmation()
        reviewedID = nil
    }

    private func submit(_ id: UUID) {
        guard !busy, reviewID == id else { return }
        sendingID = id
        Task { @MainActor in
            await model.save(confirmedOperationID: id)
            if reviewedID == id { reviewedID = nil }
            sendingID = nil
        }
    }

    private func requestClose() {
        guard !busy else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
