import Foundation
internal import SwiftUI

struct MovieNightPollCreateView: View {
    @StateObject private var model: MovieNightPollCreateModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @State private var showsDiscard = false
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         onClose: @escaping () -> Void, onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightPollCreateModel(authority: authority,
            nights: nights, makeAuthority: makeAuthority, now: now))
        self.onClose = onClose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Terminabstimmung erstellen").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("Schlage zwei bis zwölf konkrete Termine vor. Nach Veröffentlichung bleiben die Optionen fest. Eine Terminpräferenz ist noch keine Zusage für einen festgelegten Filmabend.")
                    .font(.callout)
                textFields.disabled(!model.canEdit || !contextIsCurrent)
                zoneFields.disabled(!model.canEdit || !contextIsCurrent)
                ForEach(Array(model.draft.options.enumerated()), id: \.element.id) { index, option in
                    MovieNightPollOptionFieldsView(option: binding(for: option), number: index + 1,
                        planningTimeZoneID: model.draft.planningTimeZoneID,
                        canRemove: model.draft.options.count > MovieNightPollLimits.minimumOptions) {
                            model.edit { $0.removeOption(id: option.id) }
                        }
                        .disabled(!model.canEdit || !contextIsCurrent)
                }
                Button { model.edit { $0.addOption() } } label: {
                    Label("Termin hinzufügen", systemImage: "plus.circle").frame(minHeight: 44)
                }
                .disabled(!model.canEdit || model.draft.options.count >= MovieNightPollLimits.maximumOptions || !contextIsCurrent)
                .accessibilityIdentifier("movieNight.poll.create.add-option")
                if !contextIsCurrent {
                    Text("Gruppe, Profil oder Schreibzugang wurde geändert. Die Eingaben bleiben dieser ursprünglichen Gruppe zugeordnet. Schließe das Formular und öffne es erneut.").font(.callout)
                }
                if let issue = model.validationMessage, !model.isComplete { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.create.feedback")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .appSectionReadableWidth(maximum: 760).padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.isComplete ? "Fertig" : "Abbrechen", action: requestClose).disabled(model.isSaving)
                    .accessibilityIdentifier("movieNight.poll.create.close")
            }
        }
        .interactiveDismissDisabled(model.protectsDismissal)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal, onAttempt: requestClose))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive, action: onClose)
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(model.needsStorageRetry ? "Die Speicherung ist noch nicht bestätigt. Schließen nimmt möglicherweise bereits gespeicherte Arbeit nicht zurück." : "Die Abstimmung wurde noch nicht veröffentlicht.")
        }
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { onProtectionChange?(false) }
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.hasChanges || model.needsStorageRetry,
            isSaving: model.isSaving, onClose: onClose)
        .fontDesign(displaySettings.preferredFontDesign).tint(displaySettings.tintColor)
        .accessibilityIdentifier("movieNight.poll.create.form")
    }

    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext
        _ = users.selectedUser
        _ = users.groupActivationID
        _ = groups.discovery
        return model.isCurrent
    }

    private var textFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Titel", text: Binding(get: { model.draft.title }, set: { value in model.edit { $0.title = value } }), axis: .vertical)
                .textFieldStyle(.roundedBorder).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.poll.create.title")
            Text("\(model.draft.title.count)/80 Zeichen").font(.caption)
            TextField("Optionale Notiz", text: Binding(get: { model.draft.note }, set: { value in model.edit { $0.note = value } }), axis: .vertical)
                .textFieldStyle(.roundedBorder).lineLimit(3...8).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.poll.create.note")
            Text("\(model.draft.note.count)/1000 Zeichen").font(.caption)
        }
    }

    private var zoneFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Planungszeitzone").font(.headline)
            TextField("IANA-Zeitzone, z. B. Europe/Berlin", text: Binding(get: { model.draft.planningTimeZoneID }, set: { value in model.edit { $0.planningTimeZoneID = value } }))
                .textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
                .frame(minHeight: 44).accessibilityIdentifier("movieNight.poll.create.time-zone")
            Text("Alle Eingaben und Vorschauen gelten in dieser Zeitzone. Die gespeicherten Zeitpunkte bleiben auch auf Reisen eindeutig.").font(.callout)
            if model.draft.planningTimeZoneID != TimeZone.current.identifier {
                Text("Dein Gerät zeigt Termine in \(TimeZone.current.identifier). Die Planung erfolgt in \(model.draft.planningTimeZoneID); die Detailansicht zeigt den Unterschied.").font(.callout)
            }
        }
    }

    private var saveBar: some View {
        Button {
            if model.isComplete { onClose() }
            else { Task { await model.save() } }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Abstimmung wird gespeichert") }
                Text(model.isComplete ? "Fertig" : (model.isSaving ? "Wird gespeichert" : (model.needsStorageRetry ? "Speicherung prüfen" : "Abstimmung veröffentlichen")))
                    .font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!model.isComplete && (!model.canSave || !contextIsCurrent))
        .accessibilityIdentifier("movieNight.poll.create.save")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private func binding(for option: MovieNightPollOptionDraft) -> Binding<MovieNightPollOptionDraft> {
        Binding(get: { model.draft.options.first { $0.id == option.id } ?? option }, set: { value in
            model.edit { draft in
                guard let index = draft.options.firstIndex(where: { $0.id == option.id }) else { return }
                draft.options[index] = value
            }
        })
    }

    private func requestClose() {
        guard !model.isSaving else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
