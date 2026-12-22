internal import SwiftUI

struct MovieNightFilmPollDetailView: View {
    @MovieNightTheme private var theme
    @StateObject private var model: MovieNightFilmPollBallotModel
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var movies: MovieStore
    @EnvironmentObject private var groups: CloudKitGroupStore
    @Environment(\.movieNightFilmPollLinkAction) private var openLink
    @State private var showsDiscard = false
    @State private var showsInfo = false
    @State private var showsFinalization = false
    @State private var showsWithdrawal = false
    @State private var closeToInformation = false
    @State private var closeToFinalization = false
    let onClose: () -> Void
    let onProtectionChange: ((Bool) -> Void)?

    init(poll: MovieNightPoll, groupID: String, authority: MovieNightPlanningAuthority?,
         makeAuthority: @escaping @MainActor () -> MovieNightPlanningAuthority?,
         nights: MovieNightStore, users: UserStore, movies: MovieStore,
         onClose: @escaping () -> Void = {}, onProtectionChange: ((Bool) -> Void)? = nil,
         now: @escaping @MainActor () -> Date = { Date() }) {
        _model = StateObject(wrappedValue: MovieNightFilmPollBallotModel(poll: poll,
            authority: authority?.context.groupId == groupID ? authority : nil,
            makeAuthority: makeAuthority, nights: nights, users: users, movies: movies, now: now))
        self.onClose = onClose
        self.onProtectionChange = onProtectionChange
    }

    var body: some View {
        Group {
            if showsFinalization, let authority = model.authority, let poll = model.currentPoll {
                MovieNightFilmPollFinalizationView(poll: poll, authority: authority,
                    movies: movies, nights: model.nights, users: model.users,
                    makeAuthority: model.makeAuthority, onClose: { showsFinalization = false },
                    onProtectionChange: onProtectionChange, now: model.now)
            } else if showsInfo, let authority = model.authority {
                MovieNightPollInfoView(poll: displayedPoll, authority: authority, nights: model.nights,
                    makeAuthority: model.makeAuthority, onClose: { showsInfo = false },
                    onProtectionChange: onProtectionChange, now: model.now)
            } else {
                detail
                    .movieNightPollEditorProtection(id: model.id,
                        hasChanges: model.hasChanges || model.needsStorageRetry, isSaving: model.isSaving,
                        enabled: model.authority != nil, onClose: onClose)
            }
        }
        .onChange(of: model.isProtected) { _, value in if !showsInfo && !showsFinalization { onProtectionChange?(value) } }
        .onChange(of: showsInfo) { _, value in onProtectionChange?(value || model.isProtected) }
        .onChange(of: showsFinalization) { _, value in onProtectionChange?(value || model.isProtected) }
        .onAppear { onProtectionChange?(model.isProtected) }
        .onDisappear { onProtectionChange?(false) }
    }

    private var detail: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                overview
                targetCard
                if let plan = resultPlan {
                    MovieNightFilmPollResultSnapshotView(plan: plan, event: model.currentEvent,
                        phase: model.nights.pollFinalizations.first { !$0.isRetired && $0.plan == plan }?.phase,
                        resolved: (try? displayedPoll.status()) == .resolved)
                }
                if canOpenFinalization {
                    Button(resultPlan == nil ? "Filmwahl abschließen" : "Ergebnis prüfen und zuordnen", systemImage: "checkmark.seal") {
                        requestClose(information: false, finalization: true)
                    }.appearancePrimaryAction(displaySettings).frame(minHeight: 44)
                        .disabled(model.isSaving || model.needsStorageRetry)
                        .accessibilityIdentifier("movieNight.filmPoll.openFinalization")
                }
                if let comparison {
                    resultSummary(comparison)
                    if model.authority?.actorID != nil, (try? displayedPoll.status()) == .open { ownAnswerCard }
                    ForEach(comparison.evaluation.options, id: \.option.id) { count in
                        MovieNightFilmPollOptionView(count: count, isFavorite: model.favoriteOptionIDs.contains(count.option.id),
                            canEdit: model.canEdit && contextIsCurrent, onToggle: { model.toggleFavorite(count.option.id) })
                    }
                    membersCard(comparison)
                } else {
                    Text("Die Filmabstimmung kann nicht vollständig ausgewertet werden. Vorhandene Daten bleiben erhalten.")
                        .font(.callout)
                }
            }
            .appSectionReadableWidth(maximum: 900).padding(16)
        }
        .navigationTitle("Filmabstimmung")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Zur Übersicht") { requestClose(information: false) }.disabled(model.isSaving)
            }
            if canEditInformation {
                ToolbarItem(placement: .primaryAction) {
                    Button("Bearbeiten", systemImage: "pencil") { requestClose(information: true) }
                        .disabled(model.isSaving || model.needsStorageRetry)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if model.authority?.actorID != nil, (try? displayedPoll.status()) == .open { saveBar }
        }
        .interactiveDismissDisabled(model.isProtected)
        .background(MovieNightDismissalGuard(blocked: model.isProtected,
            onAttempt: { requestClose(information: false) }))
        .confirmationDialog("Eingaben verwerfen?", isPresented: $showsDiscard, titleVisibility: .visible) {
            Button("Eingaben verwerfen", role: .destructive) { finishClose() }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text(model.needsStorageRetry ? "Die Speicherung ist noch nicht bestätigt. Schließen nimmt möglicherweise gespeicherte Arbeit nicht zurück."
                : "Deine geänderten Favoriten wurden noch nicht gespeichert.")
        }
        .confirmationDialog("Eigene Antwort zurücknehmen?", isPresented: $showsWithdrawal, titleVisibility: .visible) {
            Button("Antwort zurücknehmen", role: .destructive) { Task { _ = await model.withdraw() } }
            Button("Weiter bearbeiten", role: .cancel) {}
        } message: {
            Text("Dein Beitrag zählt danach wieder als offen. Ungespeicherte Favoritenänderungen werden dabei verworfen. Die Antworten anderer Mitglieder bleiben bestehen.")
        }
        .fontDesign(displaySettings.preferredFontDesign)
        .movieNightPage(displaySettings)
        .accessibilityIdentifier("movieNight.filmPoll.detail")
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(displayedPoll.title).font(.title2.bold()).fixedSize(horizontal: false, vertical: true)
            if let note = displayedPoll.note, !note.isEmpty { Text(note) }
            Text(statusText).font(.subheadline.bold())
            if let source = try? displayedPoll.filmContent().source {
                Text("Veröffentlichte Auswahl: \(source.name). Die gespeicherte Auswahl bleibt unabhängig davon bestehen.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
            if let issue = model.currentIssue { Text(issue).font(.callout) }
            if let message = model.message {
                Text(message).font(.callout).accessibilityIdentifier("movieNight.filmPoll.feedback")
            }
            if let sync = model.nights.pollSyncMessage(groupID: displayedPoll.groupId,
                pollID: displayedPoll.id, memberID: model.authority?.actorID) {
                Text(sync).font(.callout).accessibilityIdentifier("movieNight.filmPoll.sync")
            }
            if model.requiresReview {
                Text("Deine gespeicherte Antwort hat sich geändert. Die Eingaben in diesem Formular bleiben erhalten.")
                if let comparison, let memberID = model.authority?.actorID {
                    Text("Aktuell gespeichert: \(comparison.answerSummary(memberID: memberID))").font(.callout)
                }
                Button("Aktuellen Stand als Ausgangslage prüfen") { model.reviewLatest() }
                    .appearanceSecondaryAction(displaySettings).frame(minHeight: 44)
                    .disabled(model.currentIssue != nil || model.isSaving || model.needsStorageRetry)
                    .accessibilityIdentifier("movieNight.filmPoll.review")
            }
        }
        .fixedSize(horizontal: false, vertical: true).padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    private var targetCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Zielabend").font(.headline)
            if let event = model.currentEvent {
                Text(event.proposedStart.formatted(date: .complete, time: .shortened))
                Text(event.phaseTitle).font(.subheadline.bold())
                if let route = link(.event) {
                    Button("Filmabend öffnen", systemImage: "calendar") { openLink(route) }.frame(minHeight: 44)
                }
                if let movie = event.suggestedMovie {
                    Text("Aktuell vorgeschlagen: \(MovieNightFilmPollComparison.movieLabel(movie))")
                    if let route = link(.suggestedMovie) {
                        Button("Vorgeschlagenen Film öffnen", systemImage: "film") { openLink(route) }.frame(minHeight: 44)
                    }
                } else { Text("Für diesen Abend ist noch kein Film vorgeschlagen.").foregroundStyle(theme.metadata) }
            } else { Text("Dieser Filmabend ist nicht mehr verfügbar. Die Abstimmung bleibt als Historie lesbar.") }
        }
        .fixedSize(horizontal: false, vertical: true).padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    private var ownAnswerCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Deine Favoriten").font(.headline)
            Text("Wähle beliebig viele Filme und speichere deine ganze Auswahl ausdrücklich. Favoriten sind unabhängig von Sternen und Clubbewertungen.")
            Text(ownStateText).font(.subheadline.bold()).accessibilityIdentifier("movieNight.filmPoll.ownState")
            Button("Keine Favoriten") { model.chooseNoFavorites() }
                .movieNightChoiceButton(model.intendedState == .submitted && model.favoriteOptionIDs.isEmpty,
                    standardTint: displaySettings.tintColor)
                .frame(minHeight: 44).disabled(!model.canEdit || !contextIsCurrent)
                .accessibilityHint("Markiert eine bewusste leere Antwort. Anschließend Favoriten speichern.")
                .accessibilityIdentifier("movieNight.filmPoll.noFavorites")
            if let issue = model.selectedCandidatesIssue { Text(issue).font(.callout) }
            if model.canWithdraw {
                Button("Eigene Antwort zurücknehmen", role: .destructive) { showsWithdrawal = true }
                    .frame(minHeight: 44).disabled(!contextIsCurrent)
                    .accessibilityIdentifier("movieNight.filmPoll.withdraw")
            }
        }
        .fixedSize(horizontal: false, vertical: true).padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    private func resultSummary(_ comparison: MovieNightFilmPollComparison) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Aktueller Stimmenstand").font(.headline).accessibilityAddTraits(.isHeader)
            Text(comparison.leaderSummary)
            Text("\(comparison.evaluation.respondedMemberIDs.count) geantwortet · \(comparison.evaluation.openMemberIDs.count) offen")
            if let ownID = model.authority?.actorID {
                Text("Deine gespeicherte Antwort: \(comparison.answerSummary(memberID: ownID))").font(.callout)
            }
            if (try? displayedPoll.status()) == .open && targetIsOpen {
                Text("Die Abstimmung ist offen. Dieser Zwischenstand legt keinen endgültigen Gewinner fest.")
                    .font(.callout).foregroundStyle(theme.metadata)
            } else {
                Text("Dieser laufende Stimmenbestand bleibt als Historie lesbar. Neue Stimmen sind gesperrt. Ein festgehaltenes Ergebnis wird gesondert angezeigt.")
                    .font(.callout).foregroundStyle(theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true).padding(displaySettings.metrics.cardPadding).movieNightInsetSurface()
    }

    private func membersCard(_ comparison: MovieNightFilmPollComparison) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Antworten der Mitglieder").font(.headline).accessibilityAddTraits(.isHeader)
            ForEach(comparison.members) { member in
                VStack(alignment: .leading, spacing: 4) {
                    Text(member.name).font(.subheadline.bold())
                    Text(comparison.answerSummary(memberID: member.id)).foregroundStyle(theme.metadata)
                }.accessibilityElement(children: .combine)
            }
            Text("Es zählen die aktuellen Gruppenmitglieder. Frühere Beiträge bleiben gespeichert.")
                .font(.caption).foregroundStyle(theme.metadata)
        }
        .fixedSize(horizontal: false, vertical: true).padding(displaySettings.metrics.cardPadding).movieNightCardSurface()
    }

    private var saveBar: some View {
        Button { Task { _ = await model.save() } } label: {
            VStack(spacing: 4) {
                if model.isSaving { ProgressView().accessibilityLabel("Favoriten werden gesichert") }
                Text(model.isSaving ? "Wird gesichert" : model.needsStorageRetry ? "Speicherung prüfen" : "Favoriten speichern")
                    .font(.headline).multilineTextAlignment(.center)
            }.frame(maxWidth: .infinity, minHeight: 44)
        }
        .appearancePrimaryAction(displaySettings).disabled(!model.canSave || !contextIsCurrent)
        .padding(.horizontal, 16).padding(.vertical, 8)
        .appSectionReadableWidth(maximum: 760).movieNightBarSurface()
        .accessibilityIdentifier("movieNight.filmPoll.saveFavorites")
    }

    private var displayedPoll: MovieNightPoll { model.currentPoll ?? model.pollBaseline }
    private var contextIsCurrent: Bool {
        _ = movies.ratingWriteContext; _ = groups.discovery
        return model.isCurrent
    }
    private var comparison: MovieNightFilmPollComparison? {
        guard model.users.currentGroupId == displayedPoll.groupId else { return nil }
        return try? MovieNightFilmPollComparison(poll: displayedPoll,
            ballots: model.nights.pollBallotsByGroup[displayedPoll.groupId] ?? [], members: model.users.users,
            ownID: model.authority?.actorID, candidates: model.candidates)
    }
    private var canEditInformation: Bool {
        contextIsCurrent && model.currentIssue == nil && displayedPoll.creatorID == model.authority?.actorID
    }
    private var resultPlan: MovieNightPollFinalizationPlan? {
        if let plan = try? displayedPoll.finalizationPlan(), plan.isFilm { return plan }
        let plans = model.nights.pollFinalizations.filter {
            !$0.isRetired && $0.groupID == displayedPoll.groupId && $0.pollID == displayedPoll.id && $0.plan.isFilm
        }
        return plans.count == 1 ? plans.first?.plan : nil
    }
    private var canOpenFinalization: Bool {
        guard contextIsCurrent, model.currentPoll != nil, let actorID = model.authority?.actorID,
              model.currentEvent?.proposerUserId == actorID else { return false }
        let status = try? displayedPoll.status()
        return (status == .open && targetIsOpen) || (status == .claimed && resultPlan != nil)
    }
    private var ownStateText: String {
        switch model.intendedState {
        case .submitted: return model.favoriteOptionIDs.isEmpty ? "Keine Favoriten gewählt" : "\(model.favoriteOptionIDs.count) Favoriten ausgewählt"
        case .withdrawn: return "Antwort zurückgenommen · wieder offen"
        case nil: return "Noch nicht abgestimmt"
        }
    }
    private var statusText: String {
        guard model.currentPoll != nil else { return "Abstimmung nicht mehr verfügbar · nur lesen" }
        switch try? displayedPoll.status() {
        case .open: return targetIsOpen ? "Offen" : "Historie · Zielabend nicht mehr zur Abstimmung verfügbar"
        case .cancelled: return "Abgebrochen · Historie"
        case .claimed, .resolved: return "Beendet · Historie"
        case nil: return "Nicht lesbar · nur lesen"
        }
    }

    /// Lifecycle visibility does not depend on a selected profile or write access.
    private var targetIsOpen: Bool {
        guard !model.targetWasRetired, let event = model.currentEvent,
              (try? MovieNightFilmPollEventEligibility.validate(displayedPoll, event: event,
                actorID: displayedPoll.creatorID, creating: false)) != nil,
              model.nights.completionPermits.isEmpty else { return false }
        do {
            return try model.nights.planningIsBlocked?(displayedPoll.groupId, event.id) != true
        } catch { return false }
    }
    private func link(_ target: MovieNightFilmPollLinkRoute.Target) -> MovieNightFilmPollLinkRoute? {
        MovieNightFilmPollLinkRoute(poll: displayedPoll, movies: movies, users: model.users, nights: model.nights, target: target)
    }
    private func requestClose(information: Bool, finalization: Bool = false) {
        guard !model.isSaving else { return }
        closeToInformation = information
        closeToFinalization = finalization
        if model.hasChanges || model.needsStorageRetry { showsDiscard = true }
        else { finishClose() }
    }
    private func finishClose() {
        model.discardLocalChanges()
        if closeToFinalization { showsFinalization = true }
        else if closeToInformation { showsInfo = true }
        else { onClose() }
    }
}
