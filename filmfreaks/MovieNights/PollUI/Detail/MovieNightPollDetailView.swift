import Foundation
internal import SwiftUI

/// The planning hub supplies this inline destination; no nested navigation or
/// sheet owner is introduced for a poll or an answer session.
struct MovieNightPollDetailView: View {
    @StateObject private var model: MovieNightPollBallotModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.movieNightPollResultAction) private var openResult
    @Environment(\.timeZone) private var deviceTimeZone
    @State private var lastEditedOption: UUID?
    @State private var showsDiscard = false
    @State private var showsInfo = false
    @State private var decision: MovieNightPollFinalizationModel?
    @State private var request: MovieNightPollDecisionRequest?
    @State private var asksForDecision = false
    @State private var choice: MovieNightPollDecisionRequest.Choice?
    @State private var transitionNotice: String?
    @State private var closeIntent: CloseIntent = .overview
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    private enum CloseIntent { case overview, information }

    init(poll: MovieNightPoll, groupID: String, authority: MovieNightPlanningAuthority?,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         nights: MovieNightStore, users: UserStore, onClose: @escaping () -> Void = {},
         onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightPollBallotModel(poll: poll,
            authority: authority?.context.groupId == groupID ? authority : nil,
            makeAuthority: makeAuthority, nights: nights, users: users, now: now))
        self.onClose = onClose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        Group {
            if let decision {
                MovieNightPollFinalizationView(model: decision, onClose: {
                    if self.decision?.id == decision.id { self.decision = nil }
                }, onProtectionChange: onProtectionChange)
            } else if showsInfo, let authority = model.authority {
                MovieNightPollInfoView(poll: displayedPoll, authority: authority, nights: model.nights,
                    makeAuthority: model.makeAuthority, onClose: { showsInfo = false },
                    onProtectionChange: onProtectionChange, now: model.now)
            } else {
                detail
                    .movieNightPollEditorProtection(id: model.id, hasChanges: model.hasChanges || model.needsStorageRetry,
                        isSaving: isBusy, enabled: model.authority != nil, onClose: onClose)
            }
        }
        .onChange(of: model.isProtected) { _, protected in
            if !showsInfo && decision == nil { onProtectionChange?(protected) }
        }
        .onChange(of: showsInfo) { _, value in onProtectionChange?(value || model.isProtected) }
        .onChange(of: decision?.id) { _, _ in onProtectionChange?(decision?.protectsDismissal ?? model.isProtected) }
        .onAppear { onProtectionChange?(model.isProtected) }
        .onDisappear { onProtectionChange?(false) }
    }

    private var detail: some View {
        let poll = displayedPoll
        let comparison = model.savedComparison
        let content = comparison?.content ?? (try? model.pollBaseline.dateContent())
        let status = MovieNightPollAnswerStatus(model: model)
        let open = (try? poll.status()) == .open
        let personal = model.authority?.actorID != nil && (open || model.isProtected)
        let times = content.map { model.answerTimes(for: $0, in: deviceTimeZone) }
        let resultPlan = self.resultPlan
        return ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                MovieNightPollAnswerOverview(model: model, poll: poll, status: status,
                    statusText: statusText, comparison: comparison, times: times, open: open)
                if let plan = resultPlan {
                    MovieNightPollFrozenResultView(plan: plan, isResolved: (try? displayedPoll.status()) == .resolved,
                        canOpen: resultRoute != nil, onOpen: {
                            if let route = resultRoute { openResult(route) }
                        }, onResume: canStartFinalization ? { requestDecision() } : nil)
                }
                if let content, let times {
                    if resultPlan != nil {
                        Text("Aktuell gelesener Stimmenbestand · getrennt von der festgehaltenen Ergebnisauswertung")
                            .font(.subheadline.bold())
                    }
                    MovieNightPollOwnAnswersView(model: model, content: content, comparison: comparison,
                        times: times, showsAnswers: personal, onEdit: {
                            lastEditedOption = $0
                            transitionNotice = nil
                        })
                    if let transitionNotice {
                        Text(transitionNotice).font(.callout)
                            .accessibilityIdentifier("movieNight.poll.finalize.notice")
                    }
                    if canStartFinalization, resultPlan == nil {
                        if hasLocalFinalization {
                            Text("Eine ausdrückliche Terminwahl ist bereits lokal gesichert. Die verbindliche Übernahme ist noch zu prüfen. Fortsetzen verwendet denselben Auftrag.")
                                .font(.callout)
                        }
                        Button(hasLocalFinalization ? "Übernahme prüfen und fortsetzen" : "Termin festlegen", systemImage: "calendar.badge.checkmark") {
                            requestDecision()
                        }
                        .appearancePrimaryAction(displaySettings).frame(minHeight: 44)
                        .disabled(isBusy || model.needsStorageRetry)
                        .accessibilityIdentifier("movieNight.poll.finalize.open")
                    }
                } else {
                    Text(MovieNightPollError.unreadable.localizedDescription)
                        .font(.callout).accessibilityIdentifier("movieNight.poll.unreadable")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .appSectionReadableWidth(maximum: 1200).padding(16)
            .coordinateSpace(name: "movieNight.poll.content")
        }
        .modifier(MovieNightPollAnswerScroll(preferred: lastEditedOption))
        .navigationTitle("Terminabstimmung")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Zur Übersicht") { requestClose(.overview) }
                    .disabled(isBusy).accessibilityIdentifier("movieNight.poll.detail.close")
            }
            if canEditInformation {
                ToolbarItem(placement: .primaryAction) {
                    Button("Bearbeiten", systemImage: "pencil") { requestClose(.information) }
                        .disabled(isBusy || model.needsStorageRetry)
                        .accessibilityIdentifier("movieNight.poll.information")
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if personal && content != nil {
                MovieNightPollAnswerBar(model: model, status: status, contextIsCurrent: contextIsCurrent)
            }
        }
        .alert("Ungespeicherte Antworten", isPresented: $asksForDecision) {
            Button("Speichern und weiter") { choice = .save }.disabled(!model.canSave)
            Button("Änderungen verwerfen", role: .destructive) { choice = .discard }
            Button("Weiter bearbeiten", role: .cancel) { choice = .keep }
        } message: {
            Text("Im Vergleich zählen nur gespeicherte Antworten. Was möchtest du mit deinen Änderungen machen?")
        }
        .task(id: choice) { await completeDecisionRequest() }
        .interactiveDismissDisabled(model.isProtected || isBusy)
        .background(MovieNightDismissalGuard(blocked: model.isProtected || isBusy, onAttempt: { requestClose(.overview) }))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive) { finishClose(discard: true) }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(model.needsStorageRetry
                ? "Die Speicherung ist noch nicht bestätigt. Möglicherweise gesicherte Arbeit bleibt erhalten. Schließen nimmt sie nicht zurück."
                : "Deine geänderten Antworten wurden noch nicht gespeichert.")
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
        .accessibilityIdentifier("movieNight.poll.detail")
    }

    private var displayedPoll: MovieNightPoll { model.currentPoll ?? model.pollBaseline }
    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext
        _ = groups.discovery
        return model.isCurrent
    }
    private var canEditInformation: Bool {
        contextIsCurrent && model.currentIssue == nil && displayedPoll.creatorID == model.authority?.actorID && (try? displayedPoll.status()) == .open
            && (try? displayedPoll.validate()) != nil && (try? displayedPoll.dateContent()) != nil
    }
    private var isBusy: Bool { model.isSaving || choice != nil }
    private var canStartFinalization: Bool { contextIsCurrent && model.canEnterDecision }
    private var resultPlan: MovieNightPollFinalizationPlan? { try? displayedPoll.finalizationPlan() }
    private var hasLocalFinalization: Bool {
        model.nights.pollFinalizations.contains {
            !$0.isRetired && $0.groupID == displayedPoll.groupId && $0.pollID == displayedPoll.id && $0.plan.actorID == model.authority?.actorID
        }
    }
    private var resultRoute: MovieNightPollResultRoute? {
        guard model.currentPoll != nil else { return nil }
        return MovieNightPollResultRoute(poll: displayedPoll, movies: movies, users: model.users, nights: model.nights)
    }
    private var statusText: String {
        guard model.currentPoll != nil else { return "Abstimmung nicht mehr verfügbar" }
        switch try? displayedPoll.status() {
        case .open: return "Offen"
        case .cancelled: return "Abgebrochen"
        case .claimed: return "Ergebnis gewählt · Übernahme ausstehend"
        case .resolved: return "Ausgewertet · Filmabend festgelegt"
        case nil: return "Unbekannter oder nicht lesbarer Status · nur lesen"
        }
    }

    private func requestDecision() {
        guard !isBusy, !asksForDecision, !showsDiscard, decision == nil, !showsInfo,
              let next = MovieNightPollDecisionRequest(model) else { return }
        transitionNotice = nil
        request = next
        if next.needsDecision { asksForDecision = true }
        else { choice = .unchanged }
    }

    private func completeDecisionRequest() async {
        guard let choice, let request else { return }
        let next = await request.resolve(choice, movies: movies)
        guard self.request?.id == request.id else { return }
        defer {
            self.choice = nil
            self.request = nil
        }
        guard !Task.isCancelled, choice != .keep, decision == nil, !showsInfo else { return }
        if let next, next.isCurrent, model.canEnterDecision, !model.isProtected {
            decision = next
        } else {
            transitionNotice = "Der Vergleich konnte nicht geöffnet werden. Prüfe deine Antworten und den aktuellen Gruppenstand."
        }
    }

    private func requestClose(_ intent: CloseIntent) {
        guard !isBusy, !asksForDecision else { return }
        closeIntent = intent
        if model.hasChanges || model.needsStorageRetry { showsDiscard = true }
        else { finishClose(discard: false) }
    }

    private func finishClose(discard: Bool) {
        guard !isBusy, !asksForDecision, discard || !model.isProtected else { return }
        if closeIntent == .information && !canEditInformation { return }
        if discard { model.discardLocalChanges() }
        switch closeIntent {
        case .overview: onClose()
        case .information: showsInfo = true
        }
    }
}
