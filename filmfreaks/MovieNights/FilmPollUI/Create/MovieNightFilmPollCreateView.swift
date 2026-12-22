import Foundation
internal import SwiftUI

/// Inline destination over the existing stores and existing close handoff.
struct MovieNightFilmPollCreateView: View {
    @MovieNightTheme private var theme
    @StateObject private var model: MovieNightFilmPollCreateModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @State private var showsDiscard = false
    @State private var leavingForPollID: UUID?
    let onClose: () -> Void
    let onCreated: (UUID) -> Void
    let onPropose: (() -> Void)?
    let onProtectionChange: ((Bool) -> Void)?

    init(authority: MovieNightPlanningAuthority, nights: MovieNightStore, movies: MovieStore,
         users: UserStore, eventID: UUID? = nil, presetID: UUID? = nil,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         onClose: @escaping () -> Void, onCreated: @escaping (UUID) -> Void,
         onPropose: (() -> Void)? = nil, onProtectionChange: ((Bool) -> Void)? = nil,
         identity: MovieNightPresentationIdentity? = nil,
         timeZone: TimeZone = .current,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightFilmPollCreateModel(authority: authority,
            nights: nights, movies: movies, users: users, eventID: eventID, presetID: presetID,
            makeAuthority: makeAuthority, now: now, timeZone: timeZone, presentationIdentity: identity))
        self.onClose = onClose; self.onCreated = onCreated; self.onPropose = onPropose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        let targets = model.targetEvents
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                MovieNightPollInvitationSection(input: model.draft.invitation,
                    suggestion: model.invitationSuggestion, canEdit: model.canEdit && contextIsCurrent,
                    isEditing: Binding(get: { model.isEditingInvitation }, set: model.setInvitationEditing),
                    onApply: model.applyInvitation)
                targetSection(targets).disabled(model.isEditingInvitation)
                if model.currentEvent != nil {
                    existingPolls
                    MovieNightFilmPollCandidatePickerView(model: model, targets: targets)
                        .disabled(!contextIsCurrent || model.isEditingInvitation)
                    MovieNightFilmPollCreatePreviewView(model: model).disabled(!model.canEdit || !contextIsCurrent)
                } else {
                    Text("Wähle einen gültigen Zielabend, um Filme für die zugesagte Runde zu ordnen.")
                        .font(.callout).fixedSize(horizontal: false, vertical: true)
                }
                if !contextIsCurrent {
                    Text("Gruppe, Profil oder Schreibzugang wurde geändert. Schließe das Formular und öffne es erneut. Deine Eingaben bleiben der ursprünglichen Gruppe zugeordnet.")
                        .font(.callout)
                }
                if let issue = model.validationMessage, !model.isComplete { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).accessibilityIdentifier("movieNight.filmPoll.create.feedback")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .appSectionReadableWidth(maximum: 760).padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        // Keep the scroll identifier off the separate, pinned action.
        .accessibilityIdentifier("movieNight.filmPoll.create")
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationTitle("Filmabstimmung")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.isComplete ? "Fertig" : "Abbrechen") { requestClose() }
                    .disabled(model.isSaving || model.isEditingInvitation)
            }
        }
        .interactiveDismissDisabled(model.protectsDismissal)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal, onAttempt: { requestClose() }))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive) { finishClose() }
            Button("Weiter bearbeiten", role: .cancel) { leavingForPollID = nil }
        } message: {
            Text(model.needsStorageRetry ? "Die Speicherung ist noch nicht bestätigt. Schließen nimmt möglicherweise gesicherte Arbeit nicht zurück." : "Deine Filmabstimmung wurde noch nicht veröffentlicht.")
        }
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.hasChanges || model.needsStorageRetry,
            isSaving: model.isSaving || model.isEditingInvitation, onClose: onClose)
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { onProtectionChange?(false) }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
    }

    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext; _ = users.groupActivationID; _ = users.selectedUser; _ = groups.discovery
        return model.isCurrent
    }

    private func targetSection(_ targets: [MovieNightEvent]) -> some View {
        let targetDay = Date.FormatStyle(locale: Locale(identifier: "de_DE"),
            calendar: Calendar(identifier: .gregorian), timeZone: model.timeZone).day().year().hour().minute()
        let shortDate = targetDay.month(.abbreviated)
        return VStack(alignment: .leading, spacing: 12) {
            Text("Zielabend").font(.headline).accessibilityAddTraits(.isHeader)
            if targets.isEmpty {
                Text("Du hast derzeit keinen zulässigen eigenen Filmabend. Schlage zuerst einen Abend vor; beim Veröffentlichen einer Filmabstimmung entsteht kein neuer Termin.")
                if let onPropose {
                    Button("Filmabend vorschlagen", systemImage: "calendar.badge.plus", action: onPropose)
                        .appearanceSecondaryAction(displaySettings).frame(minHeight: 44).disabled(!contextIsCurrent || !model.canEdit)
                }
            } else {
                Picker("Eigenen Filmabend wählen", selection: Binding(get: { model.draft.eventID }, set: { if let id = $0 { model.selectEvent(id) } })) {
                    Text("Filmabend wählen").tag(Optional<UUID>.none)
                    if let id = model.draft.eventID, !targets.contains(where: { $0.id == id }) {
                        Text("Bisheriger Zielabend nicht mehr zulässig").tag(Optional(id))
                    }
                    ForEach(targets) { event in
                        Text("\(event.proposedStart.formatted(shortDate)) · \(event.phaseTitle)")
                            .tag(Optional(event.id))
                    }
                }
                .pickerStyle(.menu).frame(minHeight: 44).disabled(!model.canEdit || !contextIsCurrent)
                .accessibilityIdentifier("movieNight.filmPoll.create.targetPicker")
            }
            if let event = model.currentEvent {
                Text(event.proposedStart.formatted(targetDay.weekday(.wide).month(.wide))).font(.headline)
                Text(event.phaseTitle).font(.subheadline.bold())
                if let movie = event.suggestedMovie { Text("Derzeit vorgeschlagen: \(movie.title) (\(movie.year))") }
                Button(model.targetIsConfirmed ? "Aktueller Zielabend geprüft" : "Diesen aktuellen Zielabend bestätigen") { model.confirmTarget() }
                    .movieNightChoiceButton(model.targetIsConfirmed, standardTint: displaySettings.tintColor)
                    .frame(minHeight: 44)
                    .disabled(!model.canEdit || !contextIsCurrent || model.targetWasInvalidated)
                    .accessibilityIdentifier("movieNight.filmPoll.create.confirmTarget")
                Text("Ändern sich Datum, Status oder Film während der Eingabe, prüfe den aktuellen Abend vor der Veröffentlichung erneut.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
        }
        .padding(14).movieNightCardSurface()
    }

    @ViewBuilder private var existingPolls: some View {
        if !model.openPolls.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Bereits offene Filmabstimmungen").font(.headline)
                Text("Du kannst eine vorhandene Abstimmung öffnen oder bewusst eine weitere Auswahl vorbereiten.").font(.callout)
                ForEach(model.openPolls) { poll in
                    Button(poll.title, systemImage: "checklist") { requestClose(pollID: poll.id) }
                        .frame(minHeight: 44).appearanceSecondaryAction(displaySettings).disabled(model.isSaving || !contextIsCurrent)
                }
            }
            .padding(14).movieNightInsetSurface()
        }
    }

    private var saveBar: some View {
        Button {
            if let pollID = model.publishedPollID { onCreated(pollID) }
            else { Task { await model.save() } }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Filmabstimmung wird gespeichert") }
                Text(model.isComplete ? "Zur Abstimmung" : model.isSaving ? "Wird gespeichert" : model.needsStorageRetry ? "Speicherung prüfen" : "Filmabstimmung veröffentlichen")
                    .font(.headline).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!contextIsCurrent || (!model.isComplete && !model.canSave))
        .accessibilityIdentifier("movieNight.filmPoll.create.publish")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private func requestClose(pollID: UUID? = nil) {
        guard !model.isSaving, !model.isEditingInvitation else { return }
        leavingForPollID = pollID
        if model.protectsDismissal { showsDiscard = true } else { finishClose() }
    }

    private func finishClose() {
        if let id = leavingForPollID { onCreated(id) } else { onClose() }
    }
}
