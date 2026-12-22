import Foundation
internal import SwiftUI

struct MovieNightPollCreateView: View {
    @StateObject private var model: MovieNightPollCreateModel
    @Environment(\.dynamicTypeSize) private var textSize
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    private enum Field: Hashable { case title, note }
    @FocusState private var focusedField: Field?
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
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    MovieNightPollSelectionView(model: model, proxy: proxy)
                        .disabled(!model.canEdit || !contextIsCurrent)
                    textFields.disabled(!model.canEdit || !contextIsCurrent)
                    feedback
                }
                .fixedSize(horizontal: false, vertical: true)
                .appSectionReadableWidth(maximum: 760).padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("movieNight.poll.create.form")
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.isComplete ? "Fertig" : "Abbrechen", action: requestClose).disabled(model.isSaving)
                    .accessibilityIdentifier("movieNight.poll.create.close")
            }
        }
        .onChange(of: model.timeSession?.id) { _, opened in
            if opened != nil { focusedField = nil }
        }
        .sheet(isPresented: Binding(get: { model.timeSession != nil }, set: { shown in
            if !shown { model.cancelTime() }
        })) {
            MovieNightPollTimeSheet(model: model)
                .presentationCompactAdaptation(.sheet)
                .interactiveDismissDisabled()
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
            isSaving: model.isSaving || model.timeSession != nil, onClose: onClose)
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
    }

    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext
        _ = users.selectedUser
        _ = users.groupActivationID
        _ = groups.discovery
        return model.isCurrent
    }

    @ViewBuilder private var feedback: some View {
        if !contextIsCurrent {
            Text("Gruppe, Profil oder Schreibzugang wurde geändert. Die Eingaben bleiben dieser ursprünglichen Gruppe zugeordnet. Schließe das Formular und öffne es erneut.").font(.callout)
        }
        if model.hasChanges, model.message == nil, !model.needsStorageRetry,
           model.draft.options.count >= MovieNightPollLimits.minimumOptions,
           let issue = model.validationMessage {
            Text(issue).font(.callout)
        }
        if let message = model.message {
            Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.create.feedback")
        }
    }

    private var textFields: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Titel").font(.headline)
            TextField("Titel", text: Binding(get: { model.draft.title }, set: { value in model.edit { $0.title = value } }), axis: .vertical)
                .movieNightField().frame(minHeight: 44)
                .focused($focusedField, equals: .title)
                .accessibilityIdentifier("movieNight.poll.create.title")
            Text("\(model.draft.title.count)/80 Zeichen").font(.caption)
            Text("Optionale Notiz").font(.headline)
            TextField("Optionale Notiz", text: Binding(get: { model.draft.note }, set: { value in model.edit { $0.note = value } }), axis: .vertical)
                .movieNightField().lineLimit(3...8).frame(minHeight: 44)
                .focused($focusedField, equals: .note)
                .accessibilityIdentifier("movieNight.poll.create.note")
            Text("\(model.draft.note.count)/1000 Zeichen").font(.caption)
            Text("Nach der Veröffentlichung bleiben die Termine fest. Eine Präferenz ist noch keine Zusage für einen Filmabend.")
                .font(.footnote)
        }
    }

    private var actionTitle: String {
        if model.isComplete { return "Fertig" }
        if model.isSaving { return "Wird gespeichert" }
        if model.needsStorageRetry { return "Speicherung prüfen" }
        return "Abstimmung veröffentlichen"
    }

    private var saveBar: some View {
        Button {
            if model.isComplete { onClose() }
            else { Task { await model.save() } }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Abstimmung wird gespeichert") }
                Text(textSize.isAccessibilitySize && !model.isComplete && !model.isSaving && !model.needsStorageRetry
                    ? "Erstellen" : actionTitle)
                    .font(.headline).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!model.isComplete && (!model.canSave || !contextIsCurrent))
        .accessibilityLabel(actionTitle)
        .accessibilityIdentifier("movieNight.poll.create.save")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private func requestClose() {
        guard !model.isSaving, model.timeSession == nil else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
