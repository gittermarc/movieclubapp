//
//  MovieRouletteViewModel.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

internal import SwiftUI
import Combine

@MainActor
final class MovieRouletteViewModel: ObservableObject {

    @Published private(set) var groupName: String
    @Published private(set) var candidates: [MovieRouletteCandidate] = []
    @Published private(set) var displayCandidates: [MovieRouletteCandidate] = []
    @Published private(set) var activeDisplayIndex: Int = 0
    @Published private(set) var winningCandidate: MovieRouletteCandidate?
    @Published private(set) var isSpinning: Bool = false {
        didSet { selectionFilter.setInteractionLocked(isSpinning) }
    }
    @Published private(set) var availablePresets: [MovieRoulettePreset] = []
    @Published private(set) var selectedPresetId: UUID?
    @Published var selectedSource: MovieRouletteSource = .backlog
    @Published private(set) var poolRevision = UUID()
    @Published private(set) var activationRevision = UUID()
    @Published private(set) var decisionReviewMessage: String?
    let selectionFilter: MovieSelectionFilterSession

    private var activeGroupId: String = ""
    private var backlogCandidates: [MovieRouletteCandidate] = []
    private var excludedCandidateIds: Set<UUID> = []
    private var lastCandidateIds: [UUID] = []
    private var lastSourceCandidateIds: [UUID] = []
    private var lastPresetIds: [UUID] = []
    private var spinKickoffTask: Task<Void, Never>?
    private var spinCompletionTask: Task<Void, Never>?
    private var spinID = UUID()
    private let spinDelay: @Sendable () async -> Void
    private var filterContext: MovieSelectionFilterContext?
    private var filterInputMovies: [Movie] = []
    private var observations: [AnyCancellable] = []
    private var activationObservations: [AnyCancellable] = []
    private var frozenDecision: MovieRouletteDecision?

    init(selectionFilter: MovieSelectionFilterSession? = nil,
         spinDelay: @escaping @Sendable () async -> Void = {
             try? await Task.sleep(nanoseconds: MovieRouletteSpinEngine.animationDurationNanoseconds)
         }) {
        self.selectionFilter = selectionFilter ?? MovieSelectionFilterSession()
        self.spinDelay = spinDelay
        groupName = MovieRouletteViewModel.defaultGroupName
        observations.append(self.selectionFilter.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        })
        observations.append(self.selectionFilter.poolChanges.sink { [weak self] _ in
            self?.filterPoolDidChange()
        })
        observations.append(self.selectionFilter.$revision.dropFirst().sink { [weak self] _ in
            self?.filterDecisionDidChange()
        })
    }

    /// Observe activation edges synchronously: SwiftUI may coalesce A → B → A.
    func bindActivationSources(movies: MovieStore, users: UserStore) {
        guard activationObservations.isEmpty else { return }
        activationObservations.append(movies.$currentGroupId.dropFirst()
            .sink { [weak self] _ in self?.invalidateActivation() })
        activationObservations.append(users.$selectedUser.map { $0?.id }.removeDuplicates().dropFirst()
            .sink { [weak self] _ in self?.invalidateActivation() })
        activationObservations.append(users.$users.map { $0.map(\.id).sorted { $0.uuidString < $1.uuidString } }
            .removeDuplicates().dropFirst().sink { [weak self] _ in self?.invalidateActivation() })
    }

    var filterMovies: [Movie] {
        let ids = Set(currentSourceCandidates().map(\.id))
        return filterInputMovies.filter { ids.contains($0.id) }
    }

    var filterCandidateRefs: [MovieNightMovieRef] { currentSourceCandidates().map(\.movieRef) }

    var excludedCandidateCount: Int { excludedCandidateIds.count }

    func restoreExcludedCandidates() {
        guard !excludedCandidateIds.isEmpty else { return }
        excludedCandidateIds.removeAll()
        selectionFilter.setMetadataExcludedIDs([])
        recalculateCandidates(clearWinner: true)
    }

    private func invalidateActivation() {
        activationRevision = UUID()
        filterContext = nil
        selectionFilter.stop()
        resetForGroupActivation()
    }

    var selectedPreset: MovieRoulettePreset? {
        guard let selectedPresetId else { return nil }
        return availablePresets.first(where: { $0.id == selectedPresetId })
    }

    var resultSourceTitle: String {
        switch selectedSource {
        case .backlog:
            return "Backlog"
        case .preset:
            return selectedPreset?.displayName ?? "Auswahl"
        }
    }

    var resultMessage: String {
        switch selectedSource {
        case .backlog:
            return "Das Roulette hat für \(groupName) einen Film aus eurem Backlog ausgewählt."
        case .preset:
            if let preset = selectedPreset {
                return "Das Roulette hat für \(groupName) einen Film aus der Auswahl „\(preset.displayName)“ ausgewählt."
            }
            return "Das Roulette hat für \(groupName) einen Film aus eurer Auswahl ausgewählt."
        }
    }

    var stageDescription: String {
        if isSpinning {
            return "Das Roulette läuft gerade aus. Sobald der Strip stoppt, steht der Gewinner fest."
        }
        if winningCandidate != nil {
            return "Der Gewinner steht fest. Du kannst ihn direkt als Filmabend übernehmen oder noch einmal drehen."
        }
        return "Der leuchtende Marker zeigt am Ende den Gewinnerfilm an."
    }

    var canSuggestMovieNight: Bool {
        winningCandidate != nil && activeGroupId.isEmpty == false && !isSpinning
            && frozenDecision.map(currentDecisionMatches) == true
    }

    var canRemoveWinnerAndSpinAgain: Bool {
        winningCandidate != nil && candidates.count > 1 && isSpinning == false
    }

    var candidateCountText: String {
        switch candidates.count {
        case 0:
            return "Keine Filme"
        case 1:
            return "1 Film"
        default:
            return "\(candidates.count) Filme"
        }
    }

    var spinButtonTitle: String {
        if isSpinning {
            return "Roulette läuft"
        }
        return winningCandidate == nil ? "Roulette starten" : "Nochmal drehen"
    }

    var sourceBadgeText: String {
        switch selectedSource {
        case .backlog:
            return "Backlog"
        case .preset:
            return selectedPreset?.displayName ?? "Auswahl"
        }
    }

    var sourceDescription: String {
        switch selectedSource {
        case .backlog:
            return "Ein Spin aus dem Backlog von \(groupName). Ideal, wenn ihr euch gerade nicht entscheiden könnt."
        case .preset:
            if let preset = selectedPreset {
                return "Ein Spin aus der Auswahl „\(preset.displayName)“ für \(groupName)."
            }
            return "Wähle oder erstelle eine Auswahl für \(groupName), um daraus zu drehen."
        }
    }

    var selectedPresetSummary: String {
        guard let selectedPreset else { return "" }
        let countText = selectedPreset.movieCount == 1 ? "1 Film" : "\(selectedPreset.movieCount) Filme"
        return "\(selectedPreset.displayName) · \(countText)"
    }

    var emptyStateTitle: String {
        if activeGroupId.isEmpty {
            return "Keine Gruppe aktiv"
        }
        if filterMatchesWereExcluded { return "Alle Treffer für diese Runde entfernt" }
        if selectionFilter.state.isActive, !currentSourceCandidates().isEmpty {
            return selectionFilter.unknownIDs.isEmpty ? "Keine passenden Filme" : "Noch nicht genug Daten"
        }

        switch selectedSource {
        case .backlog:
            return "Backlog ist leer"
        case .preset:
            if availablePresets.isEmpty {
                return "Noch keine Auswahlen"
            }
            return "Auswahl ist leer"
        }
    }

    var emptyStateMessage: String {
        if activeGroupId.isEmpty {
            return "Wähle zuerst eine Gruppe aus. Dann kann Filmroulette deren Backlog oder eure Auswahlen verwenden."
        }
        if filterMatchesWereExcluded {
            return "Passende Filme wurden in dieser Runde ausdrücklich entfernt. Mit Entfernte Filme wieder einbeziehen stehen sie erneut zur Verfügung."
        }
        if selectionFilter.state.isActive, !currentSourceCandidates().isEmpty {
            return selectionFilter.unknownIDs.isEmpty
                ? "Kein Film erfüllt die aktiven Filter. Setze die Filter zurück oder ändere die Kriterien."
                : "Für ungeprüfte Filme fehlen lokale Angaben. Du kannst sie ausdrücklich einbeziehen oder die Filter zurücksetzen."
        }

        switch selectedSource {
        case .backlog:
            return "Für \(groupName) gibt es aktuell noch keine Backlog-Filme, aus denen das Roulette ziehen kann."
        case .preset:
            if availablePresets.isEmpty {
                return "Lege eine erste vordefinierte Auswahl für \(groupName) an. Danach kannst du direkt daraus drehen."
            }
            return "Die aktuell gewählte Auswahl enthält keine Filme. Bearbeite sie oder wähle eine andere Auswahl."
        }
    }

    var canManagePresets: Bool {
        activeGroupId.isEmpty == false
    }

    func update(
        backlogMovies: [Movie],
        currentGroupId: String?,
        currentGroupName: String?,
        presets: [MovieRoulettePreset],
        filterContext: MovieSelectionFilterContext? = nil
    ) {
        let previousSourceCandidates = currentSourceCandidates()
        let normalizedGroupId = Self.normalizedValue(currentGroupId)
        let resolvedGroupName = Self.resolvedName(currentGroupName)
        let normalizedPresets = MovieRoulettePreset.normalized(presets, groupId: normalizedGroupId)
        let nextPresetIds = normalizedPresets.map(\.id)
        let previousGroupId = activeGroupId
        let previousSelectedPresetId = selectedPresetId
        let previousFilterContext = self.filterContext
        let contextWasReactivated = previousFilterContext != nil && previousFilterContext != filterContext
        if contextWasReactivated { activationRevision = UUID() }
        self.filterContext = filterContext

        let backlogIndex = MovieRouletteBacklogIndex(backlogMovies: backlogMovies, activeGroupId: normalizedGroupId)
        backlogCandidates = backlogIndex.candidates
        filterInputMovies = backlogIndex.presetManagementMovies

        if normalizedGroupId != activeGroupId || contextWasReactivated {
            selectedSource = .backlog
            selectedPresetId = nil
        }

        if normalizedPresets.contains(where: { $0.id == selectedPresetId }) == false {
            selectedPresetId = normalizedPresets.first?.id
        }

        activeGroupId = normalizedGroupId
        groupName = resolvedGroupName
        availablePresets = normalizedPresets
        refreshFilterFacts()

        let sourceCandidates = currentSourceCandidates()
        let sourceCandidateIds = sourceCandidates.map(\.id)
        let shouldResetSession = normalizedGroupId != previousGroupId || sourceCandidateIds != lastSourceCandidateIds
            || sourceCandidates != previousSourceCandidates
            || nextPresetIds != lastPresetIds || previousSelectedPresetId != selectedPresetId || previousFilterContext != filterContext

        if shouldResetSession {
            excludedCandidateIds.removeAll()
            selectionFilter.setMetadataExcludedIDs([])
        }

        let nextCandidates = applyExclusions(to: sourceCandidates)
        let nextCandidateIds = nextCandidates.map(\.id)

        candidates = nextCandidates
        lastCandidateIds = nextCandidateIds
        lastSourceCandidateIds = sourceCandidateIds
        lastPresetIds = nextPresetIds

        if shouldResetSession {
            resetState(clearWinner: true)
        } else if displayCandidates.isEmpty && nextCandidates.isEmpty == false {
            resetStrip(with: nextCandidates)
        }
    }

    /// A textual group ID can be active again after A → B → A. Its previous
    /// spin and preset selections still belong to the earlier activation.
    func resetForGroupActivation() {
        decisionReviewMessage = nil
        selectedSource = .backlog
        selectedPresetId = nil
        excludedCandidateIds.removeAll()
        selectionFilter.setMetadataExcludedIDs([])
        recalculateCandidates(clearWinner: true)
    }

    func selectSource(_ source: MovieRouletteSource) {
        guard selectedSource != source else { return }
        selectedSource = source
        selectionFilter.invalidateMetadataScope()
        excludedCandidateIds.removeAll()
        selectionFilter.setMetadataExcludedIDs([])
        refreshFilterFacts()
        recalculateCandidates(clearWinner: true)
    }

    func selectPreset(_ presetId: UUID) {
        guard selectedPresetId != presetId else { return }
        selectedPresetId = presetId
        selectionFilter.invalidateMetadataScope()
        excludedCandidateIds.removeAll()
        selectionFilter.setMetadataExcludedIDs([])
        refreshFilterFacts()
        recalculateCandidates(clearWinner: true)
    }

    func spin() {
        selectionFilter.refreshDecision()
        guard !candidates.isEmpty, !isSpinning, !selectionFilter.enrichment.isRunning else { return }
        guard let plan = MovieRouletteSpinEngine.makePlan(from: candidates) else { return }
        let revision = poolRevision
        let decision = MovieRouletteDecision(movieRefs: candidates.map(\.movieRef), poolRevision: revision,
            filterRevision: selectionFilter.revision, activationRevision: activationRevision)
        frozenDecision = decision
        decisionReviewMessage = nil
        spinID = UUID()
        let requestID = spinID
        let delay = spinDelay

        spinKickoffTask?.cancel()
        spinCompletionTask?.cancel()
        isSpinning = true
        winningCandidate = nil
        displayCandidates = plan.displayCandidates
        activeDisplayIndex = plan.initialIndex

        spinKickoffTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard Task.isCancelled == false else { return }
            guard let self, self.poolRevision == revision, self.spinID == requestID else { return }
            self.activeDisplayIndex = plan.targetIndex
        }

        spinCompletionTask = Task { [weak self] in
            await delay()
            guard Task.isCancelled == false else { return }
            await MainActor.run {
                guard Task.isCancelled == false else { return }
                self?.selectionFilter.refreshDecision()
                guard let self, self.poolRevision == revision, self.spinID == requestID,
                      self.currentDecisionMatches(decision),
                      self.candidates.contains(where: { $0.id == plan.winningCandidate.id }) else { return }
                self.winningCandidate = plan.winningCandidate
                self.isSpinning = false
            }
        }
    }

    /// Await the already-issued animation result without starting another spin.
    /// The usual pool and activation checks still decide whether it is usable.
    func waitForSpinCompletion() async {
        await spinCompletionTask?.value
    }

    func removeWinningCandidateAndSpinAgain() {
        guard let winningCandidate, canRemoveWinnerAndSpinAgain else { return }
        guard validateWinnerForAdoption(candidateID: winningCandidate.id, expectedPoolRevision: poolRevision) else { return }
        guard removeCandidateFromCurrentSession(candidateId: winningCandidate.id) else { return }
        if candidates.isEmpty == false {
            spin()
        }
    }

    /// Explicit action boundary. Time can expire while the result or proposal
    /// stays open; a previous match is never renewed by displaying that result.
    @discardableResult
    func validateWinnerForAdoption(candidateID: UUID, expectedPoolRevision: UUID) -> Bool {
        selectionFilter.refreshDecision()
        guard poolRevision == expectedPoolRevision, winningCandidate?.id == candidateID,
              !isSpinning, let frozenDecision, currentDecisionMatches(frozenDecision) else { return false }
        return true
    }

    private func currentDecisionMatches(_ decision: MovieRouletteDecision) -> Bool {
        decision.poolRevision == poolRevision
            && decision.filterRevision == selectionFilter.revision
            && decision.activationRevision == activationRevision
            && decision.movieRefs == candidates.map(\.movieRef)
    }

    @discardableResult
    func removeCandidateFromCurrentSession(candidateId: UUID) -> Bool {
        let sourceCandidateIds = currentSourceCandidates().map(\.id)
        guard sourceCandidateIds.contains(candidateId) else { return false }

        excludedCandidateIds.insert(candidateId)
        selectionFilter.setMetadataExcludedIDs(excludedCandidateIds)
        let nextCandidates = applyExclusions(to: currentSourceCandidates())
        candidates = nextCandidates
        lastCandidateIds = nextCandidates.map(\.id)
        lastSourceCandidateIds = sourceCandidateIds
        resetState(clearWinner: true)
        return true
    }

    private func recalculateCandidates(clearWinner: Bool) {
        let sourceCandidates = currentSourceCandidates()
        candidates = applyExclusions(to: sourceCandidates)
        lastCandidateIds = candidates.map(\.id)
        lastSourceCandidateIds = sourceCandidates.map(\.id)
        resetState(clearWinner: clearWinner)
    }

    private func currentSourceCandidates() -> [MovieRouletteCandidate] {
        switch selectedSource {
        case .backlog:
            return backlogCandidates
        case .preset:
            return MovieRouletteCandidate.buildPresetCandidates(from: selectedPreset)
        }
    }

    private func applyExclusions(to sourceCandidates: [MovieRouletteCandidate]) -> [MovieRouletteCandidate] {
        sourceCandidates.filter {
            !excludedCandidateIds.contains($0.id)
                && (filterContext == nil || !selectionFilter.state.isActive || selectionFilter.includes($0.id))
        }
    }

    private var filterMatchesWereExcluded: Bool {
        candidates.isEmpty && currentSourceCandidates().contains {
            excludedCandidateIds.contains($0.id)
                && (filterContext == nil || !selectionFilter.state.isActive || selectionFilter.includes($0.id))
        }
    }

    private func refreshFilterFacts() {
        guard let filterContext else { return }
        selectionFilter.update(movies: filterMovies, context: filterContext,
            candidateIDs: Set(currentSourceCandidates().map(\.id)))
    }

    private func filterPoolDidChange() {
        let next = applyExclusions(to: currentSourceCandidates())
        guard next.map(\.id) != candidates.map(\.id) else { return }
        candidates = next
        lastCandidateIds = next.map(\.id)
        resetState(clearWinner: true)
    }

    private func filterDecisionDidChange() {
        let hadDecision = isSpinning || winningCandidate != nil || frozenDecision != nil
        resetState(clearWinner: true)
        if hadDecision {
            decisionReviewMessage = "Die Filter oder der Datenstand haben sich geändert. Prüfe den Kandidatenpool und starte die Auslosung erneut."
        }
    }

    private func resetState(clearWinner: Bool) {
        frozenDecision = nil
        poolRevision = UUID()
        spinID = UUID()
        spinKickoffTask?.cancel()
        spinCompletionTask?.cancel()
        spinKickoffTask = nil
        spinCompletionTask = nil
        isSpinning = false
        if clearWinner {
            winningCandidate = nil
        }
        resetStrip(with: candidates)
    }

    private func resetStrip(with candidates: [MovieRouletteCandidate]) {
        displayCandidates = MovieRouletteSpinEngine.idleStrip(for: candidates)
        activeDisplayIndex = MovieRouletteSpinEngine.idleIndex(for: candidates)
    }

    private static let defaultGroupName = "deiner Gruppe"

    private static func resolvedName(_ value: String?) -> String {
        let trimmed = normalizedValue(value)
        return trimmed.isEmpty ? defaultGroupName : trimmed
    }

    private static func normalizedValue(_ value: String?) -> String {
        (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
