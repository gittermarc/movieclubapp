import Combine
import Foundation

/// Edits one original personal key. Local failure never resets the selection.
@MainActor
final class MovieNightReminderEditorModel: ObservableObject {
    let admission: any MovieNightReminderAdmission
    let services: MovieNightReminderServices
    @Published private(set) var selection: MovieNightReminderLeadTime
    @Published private(set) var savedChoice: MovieNightReminderChoice?
    @Published private(set) var status: MovieNightReminderStatus?
    @Published private(set) var issue: String?
    @Published private(set) var feedback: String?
    @Published private(set) var isSaving = false
    @Published private(set) var isCheckingPermission = false
    @Published private(set) var isValid = true
    @Published private(set) var permissionState: NotificationsPermissionState
    @Published private(set) var systemIssues: [String] = []
    @Published var showsDiscardConfirmation = false
    var onClose: (@MainActor () -> Void)?
    var onKeepEditing: (@MainActor () -> Void)?
    private var baseline: MovieNightReminderLeadTime
    private var command: MovieNightReminderCommand?
    private var discarded = false
    private var observations: [AnyCancellable] = []
    private var system: MovieNightReminderSystemState
    private var latestSourceIssue: String?

    init(admission: any MovieNightReminderAdmission, services: MovieNightReminderServices) throws {
        guard admission.isCurrent else { throw MovieNightReminderPersistenceError.invalidAdmission }
        self.admission = admission; self.services = services
        let current = try services.preferences.snapshot().first { $0.key == admission.key }
        savedChoice = current
        let initial = current?.endReason == nil ? current?.leadTime ?? .off : .off
        selection = initial; baseline = initial
        permissionState = services.permissions.state
        system = services.reconciler.state
        latestSourceIssue = services.sourceIssue()
        observations.append(services.preferences.$revision.dropFirst().sink { [weak self] _ in self?.refreshProjection() })
        observations.append(services.reconciler.$state.dropFirst().sink { [weak self] value in
            self?.system = value; self?.refreshProjection()
        })
        observations.append(services.permissions.$state.dropFirst().sink { [weak self] value in
            guard let self, self.admission.isCurrent, self.isValid else { return }
            self.permissionState = value
            self.refreshProjection()
        })
        observations.append(services.sourceChanges.sink { [weak self] value in
            self?.latestSourceIssue = value; self?.refreshProjection()
        })
        refreshProjection()
    }

    var isDirty: Bool { selection != baseline }
    var key: MovieNightReminderKey { admission.key }
    var profileLabel: String {
        let name: String
        if case .available(let facts) = services.source(key) { name = facts.memberName }
        else { name = savedChoice?.memberName ?? "Ausgewähltes Profil" }
        return "\(name) · Profil \(key.memberID.uuidString)"
    }
    var groupLabel: String { "\(admission.source.groupName) · Gruppe \(key.groupID)" }

    var activationIssue: String? {
        guard isValid, admission.isCurrent else { return MovieNightReminderPersistenceError.invalidAdmission.localizedDescription }
        guard case .available(let facts) = services.source(key), admission.matches(facts) else {
            return "Die aktuelle Quelle ist noch nicht bestätigt. Ausschalten bleibt mit gültigem persönlichem Kontext möglich."
        }
        do {
            _ = try MovieNightCalendarEligibility.validate(eventID: key.eventID, groupID: key.groupID,
                events: [facts.event], responses: facts.responses, memberIDs: facts.memberIDs, now: services.now())
            return nil
        } catch { return error.localizedDescription }
    }

    func setSelection(_ value: MovieNightReminderLeadTime) {
        guard !isSaving, isValid, selection != value else { return }
        selection = value; command = nil; issue = nil; feedback = nil; discarded = false
    }

    func save() async {
        guard !isSaving, isValid, admission.isCurrent else { return }
        if selection != .off, let activationIssue { issue = activationIssue; return }
        isSaving = true; issue = nil; feedback = nil
        let operation = command ?? MovieNightReminderCommand(operationID: UUID(), key: key, leadTime: selection)
        command = operation
        do {
            let acceptance = try await services.preferences.set(operation, admission: admission,
                source: services.source(key), now: services.now())
            // A durable acceptance keeps its original key even after retirement.
            guard isValid, admission.isCurrent else { isSaving = false; return }
            let current = try services.preferences.snapshot().first { $0.key == key }
            savedChoice = current
            baseline = selection
            command = nil
            feedback = current?.choiceID == acceptance.choiceID
                ? "Persönlicher Wunsch dauerhaft gespeichert. Der Systemstatus wird getrennt geprüft."
                : "Dieser Auftrag wurde bereits angenommen. Inzwischen gilt die neuere gespeicherte Wahl dieses Profils."
            services.requestReconcile()
            refreshProjection()
        } catch {
            if isValid, admission.isCurrent {
                issue = "\(error.localizedDescription) Deine Auswahl bleibt erhalten. Mit Speichern erneut versuchen."
            }
        }
        isSaving = false
    }

    /// This never requests permission; used once at form entry and on activation.
    func refreshSettings() async {
        guard !isCheckingPermission, isValid, admission.isCurrent else { return }
        isCheckingPermission = true
        _ = await services.permissions.refreshSettings()
        guard isValid, admission.isCurrent else { isCheckingPermission = false; return }
        permissionState = services.permissions.state
        services.requestReconcile()
        refreshProjection()
        isCheckingPermission = false
    }

    /// Only the explicit button uses this action. Denial never prompts again.
    func requestPermission() async {
        guard !isCheckingPermission, isValid, admission.isCurrent else { return }
        isCheckingPermission = true
        let current = await services.permissions.refreshSettings()
        guard isValid, admission.isCurrent else { isCheckingPermission = false; return }
        if current == .known(.notDetermined) {
            _ = await services.permissions.requestAuthorizationFromUserAction()
        }
        guard isValid, admission.isCurrent else { isCheckingPermission = false; return }
        permissionState = services.permissions.state
        services.requestReconcile()
        refreshProjection()
        isCheckingPermission = false
    }

    func retrySystem() async { await refreshSettings() }

    func openSettings() {
        guard isValid, admission.isCurrent else { return }
        services.openSettings()
    }

    func requestClose() -> Bool {
        guard !isSaving else { return false }
        if isDirty && !discarded { showsDiscardConfirmation = true; return false }
        return true
    }

    func cancel() { if requestClose() { onClose?() } }
    func discardAndClose() { discarded = true; showsDiscardConfirmation = false; onClose?() }
    func keepEditing() { showsDiscardConfirmation = false; onKeepEditing?() }
    func invalidate() { isValid = false; feedback = nil; issue = nil }

    private func refreshProjection() {
        guard isValid, admission.isCurrent else { return }
        do {
            savedChoice = try services.preferences.snapshot().first { $0.key == key }
            status = savedChoice.map { .project(choice: $0, system: system, permission: permissionState) }
            systemIssues = ([latestSourceIssue].compactMap { $0 } + system.issues)
        } catch { issue = error.localizedDescription }
    }
}
