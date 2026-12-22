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
    @State private var showsFinalization = false
    @State private var closeIntent: CloseIntent = .overview
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    private enum CloseIntent { case overview, information, finalization }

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
            if showsFinalization, let authority = model.authority, let poll = model.currentPoll {
                MovieNightPollFinalizationView(poll: poll, authority: authority, movies: movies,
                    nights: model.nights, users: model.users,
                    makeAuthority: { model.makeAuthority() ?? authority }, onClose: { showsFinalization = false },
                    onProtectionChange: onProtectionChange, now: model.now)
            } else if showsInfo, let authority = model.authority {
                MovieNightPollInfoView(poll: displayedPoll, authority: authority, nights: model.nights,
                    makeAuthority: model.makeAuthority, onClose: { showsInfo = false },
                    onProtectionChange: onProtectionChange, now: model.now)
            } else {
                detail
                    .movieNightPollEditorProtection(id: model.id, hasChanges: model.hasChanges || model.needsStorageRetry,
                        isSaving: model.isSaving, enabled: model.authority != nil, onClose: onClose)
            }
        }
        .onChange(of: model.isProtected) { _, protected in
            if !showsInfo && !showsFinalization { onProtectionChange?(protected) }
        }
        .onChange(of: showsInfo) { _, value in onProtectionChange?(value || model.isProtected) }
        .onChange(of: showsFinalization) { _, value in onProtectionChange?(value || model.isProtected) }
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
                        }, onResume: canStartFinalization ? { requestClose(.finalization) } : nil)
                }
                if let content, let times {
                    if resultPlan != nil {
                        Text("Aktuell gelesener Stimmenbestand · getrennt von der festgehaltenen Ergebnisauswertung")
                            .font(.subheadline.bold())
                    }
                    MovieNightPollOwnAnswersView(model: model, content: content, comparison: comparison,
                        times: times, showsAnswers: personal, onEdit: { lastEditedOption = $0 })
                    if canStartFinalization, resultPlan == nil {
                        if hasLocalFinalization {
                            Text("Eine ausdrückliche Terminwahl ist bereits lokal gesichert. Die verbindliche Übernahme ist noch zu prüfen; Fortsetzen verwendet denselben Auftrag.")
                                .font(.callout)
                        }
                        Button(hasLocalFinalization ? "Übernahme prüfen und fortsetzen" : "Abstimmungstermin festlegen", systemImage: "calendar.badge.checkmark") {
                            requestClose(.finalization)
                        }
                        .appearancePrimaryAction(displaySettings).frame(minHeight: 44)
                        .disabled(model.isSaving || model.needsStorageRetry)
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
                    .disabled(model.isSaving).accessibilityIdentifier("movieNight.poll.detail.close")
            }
            if canEditInformation {
                ToolbarItem(placement: .primaryAction) {
                    Button("Bearbeiten", systemImage: "pencil") { requestClose(.information) }
                        .disabled(model.isSaving || model.needsStorageRetry)
                        .accessibilityIdentifier("movieNight.poll.information")
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if personal && content != nil {
                MovieNightPollAnswerBar(model: model, status: status, contextIsCurrent: contextIsCurrent)
            }
        }
        .interactiveDismissDisabled(model.isProtected)
        .background(MovieNightDismissalGuard(blocked: model.isProtected, onAttempt: { requestClose(.overview) }))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive) { finishClose() }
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
    private var canStartFinalization: Bool {
        guard contextIsCurrent, model.currentPoll != nil, displayedPoll.creatorID == model.authority?.actorID,
              displayedPoll.issue == nil, !model.needsStorageRetry else { return false }
        let status = try? displayedPoll.status()
        return (status == .open && model.currentIssue == nil) || status == .claimed
    }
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

    private func requestClose(_ intent: CloseIntent) {
        guard !model.isSaving else { return }
        closeIntent = intent
        if model.hasChanges || model.needsStorageRetry { showsDiscard = true }
        else { finishClose() }
    }

    private func finishClose() {
        if closeIntent == .information && !canEditInformation { return }
        if closeIntent == .finalization && !canStartFinalization { return }
        model.discardLocalChanges()
        switch closeIntent {
        case .overview: onClose()
        case .information: showsInfo = true
        case .finalization: showsFinalization = true
        }
    }
}
