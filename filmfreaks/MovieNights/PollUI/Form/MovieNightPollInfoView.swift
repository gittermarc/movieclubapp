import Foundation
internal import SwiftUI

struct MovieNightPollInfoView: View {
    @StateObject private var model: MovieNightPollInfoModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var users: UserStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @State private var showsDiscard = false
    @State private var showsCancel = false
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(poll: MovieNightPoll, authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         onClose: @escaping () -> Void, onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightPollInfoModel(poll: poll,
            authority: authority, nights: nights, makeAuthority: makeAuthority, now: now))
        self.onClose = onClose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Abstimmung bearbeiten").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text(isFilm ? "Die veröffentlichten Filmkandidaten bleiben fest. Titel und Notiz ändern keine Stimmen."
                    : "Die veröffentlichten Terminoptionen bleiben fest. Titel und Notiz ändern keine Stimmen.").font(.callout)
                fields.disabled(!model.canEdit || !contextIsCurrent)
                if model.requiresReview { reviewCard }
                if let issue = model.availabilityIssue { Text(issue).font(.callout) }
                if let issue = model.textIssue { Text(issue).font(.callout) }
                if let message = model.message {
                    Text(message).font(.callout).accessibilityIdentifier("movieNight.poll.info.feedback")
                }
                if !model.isComplete {
                    Button("Abstimmung abbrechen", role: .destructive) { showsCancel = true }
                        .frame(minHeight: 44).disabled(!model.canCancel || !contextIsCurrent)
                        .accessibilityIdentifier("movieNight.poll.info.cancel-poll")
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
                Button(model.isComplete ? "Fertig" : "Abbrechen", action: requestClose)
                    .disabled(model.isSaving).accessibilityIdentifier("movieNight.poll.info.close")
            }
        }
        .interactiveDismissDisabled(model.protectsDismissal)
        .background(MovieNightDismissalGuard(blocked: model.protectsDismissal, onAttempt: requestClose))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive, action: onClose)
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(model.needsStorageRetry ? "Die Speicherung ist noch nicht bestätigt. Schließen nimmt möglicherweise bereits gespeicherte Arbeit nicht zurück." : "Deine Änderungen an Titel und Notiz wurden noch nicht übernommen.")
        }
        .confirmationDialog("Abstimmung ausdrücklich abbrechen?", isPresented: $showsCancel, titleVisibility: .visible) {
            Button("Abstimmung abbrechen", role: .destructive) { Task { await model.save(cancel: true) } }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(isFilm ? "Die Filme und bisherigen Favoriten bleiben lesbar. Niemand kann danach weiter abstimmen. Ungespeicherte Titel- und Notizänderungen werden dabei nicht übernommen."
                : "Die Termine und bisherigen Antworten bleiben lesbar. Niemand kann danach weiter abstimmen. Ungespeicherte Titel- und Notizänderungen werden dabei nicht übernommen.")
        }
        .onAppear { onProtectionChange?(model.protectsDismissal) }
        .onChange(of: model.protectsDismissal) { _, value in onProtectionChange?(value) }
        .onDisappear { onProtectionChange?(false) }
        .movieNightPollEditorProtection(id: model.id, hasChanges: model.hasChanges || model.needsStorageRetry,
            isSaving: model.isSaving, onClose: onClose)
        .fontDesign(displaySettings.preferredFontDesign).tint(displaySettings.tintColor)
        .accessibilityIdentifier("movieNight.poll.info.form")
    }

    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext
        _ = users.selectedUser
        _ = users.groupActivationID
        _ = groups.discovery
        return model.isCurrent
    }

    private var isFilm: Bool { (try? model.baseline.kind()) == .film }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Titel", text: Binding(get: { model.title }, set: model.setTitle), axis: .vertical)
                .textFieldStyle(.roundedBorder).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.poll.info.title")
            Text("\(model.title.count)/80 Zeichen").font(.caption)
            TextField("Optionale Notiz", text: Binding(get: { model.note }, set: model.setNote), axis: .vertical)
                .textFieldStyle(.roundedBorder).lineLimit(3...8).frame(minHeight: 44)
                .accessibilityIdentifier("movieNight.poll.info.note")
            Text("\(model.note.count)/1000 Zeichen").font(.caption)
        }
    }

    private var reviewCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Die Abstimmung wurde inzwischen geändert", systemImage: "exclamationmark.triangle").font(.headline)
            Text("Deine Texte wurden nicht ersetzt. Prüfe zuerst den aktuellen gespeicherten Stand.").font(.callout)
            if let latest = model.latest {
                Text("Aktueller Titel: \(latest.title)")
                Text("Aktuelle Notiz: \(latest.note ?? "Keine Notiz")")
                Button("Diesen Stand als Ausgangslage prüfen") { model.reviewLatest() }
                    .frame(minHeight: 44).disabled(!model.canEdit || !contextIsCurrent)
                    .accessibilityIdentifier("movieNight.poll.info.review")
            }
        }
        .padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    private var saveBar: some View {
        Button {
            if model.isComplete { onClose() }
            else { Task { await model.save() } }
        } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Abstimmung wird gespeichert") }
                Text(model.isComplete ? "Fertig" : (model.isSaving ? "Wird gespeichert" : (model.needsStorageRetry ? "Speicherung prüfen" : "Änderungen speichern")))
                    .font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!model.isComplete && (!model.canSave || !contextIsCurrent))
        .accessibilityIdentifier("movieNight.poll.info.save")
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private func requestClose() {
        guard !model.isSaving else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
