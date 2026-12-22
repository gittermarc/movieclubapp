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
    let onPublished: (MovieNightPoll) -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(authority: MovieNightPlanningAuthority, nights: MovieNightStore,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority,
         onClose: @escaping () -> Void, onPublished: @escaping (MovieNightPoll) -> Void,
         onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightPollCreateModel(authority: authority,
            nights: nights, makeAuthority: makeAuthority, now: now))
        self.onClose = onClose
        self.onPublished = onPublished
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        ZStack {
            // Keep the calendar mounted with its real scroll position and month.
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        MovieNightPollSelectionView(model: model, proxy: proxy)
                            .disabled(!model.canEditCalendar || !contextIsCurrent)
                        if !model.isReviewing { feedback }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .appSectionReadableWidth(maximum: 760).padding(16)
                }
                .accessibilityIdentifier("movieNight.poll.create.form")
            }
            .opacity(model.isReviewing ? 0 : 1)
            .accessibilityHidden(model.isReviewing)
            .allowsHitTesting(!model.isReviewing)
            if model.isReviewing {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        feedback
                        MovieNightPollReviewView(model: model, contextIsCurrent: contextIsCurrent)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .appSectionReadableWidth(maximum: 760).padding(16)
                }
                .accessibilityIdentifier("movieNight.poll.review.form")
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { saveBar }
        .navigationTitle(model.isReviewing ? "Termine prüfen" : "Terminabstimmung")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(model.isComplete ? "Zur Übersicht" : "Abbrechen", action: requestClose).disabled(model.blocksHandoff)
                    .accessibilityIdentifier("movieNight.poll.create.close")
            }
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
            isSaving: model.blocksHandoff, onClose: onClose)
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

    private var actionTitle: String {
        if !model.isReviewing { return "Termine prüfen (\(model.draft.options.count))" }
        if model.isComplete { return "Zur Übersicht" }
        if model.isSaving { return "Wird gespeichert" }
        if model.needsStorageRetry { return "Speicherung prüfen" }
        return "Abstimmung veröffentlichen"
    }

    private var saveBar: some View {
        VStack(spacing: 6) {
            if model.isComplete {
                Text("Die Frage lässt sich gerade nicht öffnen. Prüfe die Übersicht der ursprünglichen Gruppe.")
                    .font(.footnote).fixedSize(horizontal: false, vertical: true)
                Button(action: onClose) { actionLabel }
                    .appearancePrimaryAction(displaySettings)
                    .accessibilityIdentifier("movieNight.poll.create.overview")
            } else if model.isReviewing {
                Button(action: publish) { actionLabel }
                    .appearancePrimaryAction(displaySettings)
                    .disabled(!model.canSave || !contextIsCurrent)
                    .accessibilityIdentifier("movieNight.poll.create.save")
            } else {
                Button(action: model.beginReview) { actionLabel }
                    .appearancePrimaryAction(displaySettings)
                    .disabled(!model.canReview || !contextIsCurrent)
                    .accessibilityIdentifier("movieNight.poll.create.review")
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
    }

    private var actionLabel: some View {
        VStack(spacing: 4) {
            if model.isSaving { ProgressView().accessibilityHidden(true) }
            Text(actionTitle).font(.headline).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .accessibilityLabel(actionTitle)
    }

    private func publish() {
        guard !model.isComplete, contextIsCurrent, !model.blocksHandoff else { return }
        Task { @MainActor in
            await model.save()
            if let poll = model.takePublishedPoll() { onPublished(poll) }
        }
    }

    private func requestClose() {
        guard !model.blocksHandoff else { return }
        if model.protectsDismissal { showsDiscard = true }
        else { onClose() }
    }
}
