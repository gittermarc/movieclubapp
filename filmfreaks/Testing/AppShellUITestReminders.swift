#if DEBUG
import Combine
import Foundation

/// The real process owner shares the shell's stores. Only system IO and the
/// clock are local to the explicit, isolated UI session.
@MainActor
final class AppShellUITestReminders: ObservableObject {
    static var isEnabled: Bool {
        AppShellUITestConfiguration.isEnabled
            && ProcessInfo.processInfo.arguments.contains("-shell-ui-personal-reminders")
    }

    let owner: MovieNightReminderProcessOwner
    let client: AppShellUITestReminderClient
    let permissions: NotificationsPermissionManager
    var preferences: MovieNightReminderPreferenceStore { owner.preferences }
    var reconciler: MovieNightReminderReconciler { owner.reconciler }
    @Published private(set) var desiredCount = 0
    @Published private(set) var receiptCount = 0
    @Published private(set) var settingsOpenCount = 0
    @Published private(set) var isReady = false
    private weak var fixture: AppShellUITestFixture?
    private var preferenceObservation: AnyCancellable?
    private var systemObservation: AnyCancellable?

    var permissionRequests: Int { client.permissionRequests }

    init(fixture: AppShellUITestFixture) {
        self.fixture = fixture
        let root = AppShellUITestConfiguration.rootURL
        let clock = fixture.movieNightClock
        let client = AppShellUITestReminderClient(root: root,
            now: { clock?.now ?? AppShellUITestClubData.now })
        self.client = client
        permissions = client.permissions
        owner = MovieNightReminderProcessOwner(movies: fixture.movieStore, users: fixture.userStore,
            nights: fixture.movieNightStore, groups: fixture.groupStore,
            preferences: MovieNightReminderPreferenceStore(persistence: MovieNightReminderFilePersistence(
                rootURL: root, fileName: "reminder-ui-fixture-v1.json")),
            ledger: MovieNightReminderSourceLedger(persistence: MovieNightReminderFilePersistence(
                rootURL: root, fileName: "reminder-ui-sources-v1.json")),
            client: client, permissions: permissions,
            openingReceipts: MovieNightReminderReceiptStore(persistence: MovieNightReminderFilePersistence(
                rootURL: root, fileName: "reminder-ui-receipts-v1.json")),
            now: { client.now },
            allowsRuntime: { AppShellUITestReminders.isEnabled && DataSafetyRuntime.requiresIsolation },
            observesSystem: false)
        preferenceObservation = preferences.$revision.dropFirst().sink { [weak self] _ in
            self?.refreshDesiredCount()
        }
        systemObservation = reconciler.$state.dropFirst().sink { [weak self] state in
            guard state.phase != .reconciling else { return }
            self?.refreshReceiptCount()
        }
    }

    var services: MovieNightReminderServices {
        var services = MovieNightReminderServices.live(owner: owner, permissions: permissions)
        services.openSettings = { [weak self] in self?.settingsOpenCount += 1 }
        return services
    }

    func prepare() async {
        guard let fixture, !isReady else { return }
        await fixture.movieNightStore.initialLoadTask?.value
        let context = fixture.movieStore.ratingWriteContext
        fixture.refreshCoordinator.contextDidChange(context)
        let result = await fixture.requestRefresh(.startup, context: context)
        guard result.status == .succeeded, let group = context.groupId,
              owner.movies.ratingWriteContext == context, owner.accessIsConfirmed(group) else {
            fixture.continuationPreparationError = "Der lokale Startabgleich hat den Gruppenzugriff nicht bestätigt."
            return
        }
        _ = await permissions.refreshSettings()
        owner.requestReconcile()
        await reconciler.waitUntilIdle()
        refreshDesiredCount()
        refreshReceiptCount()
        isReady = true
    }

    private func refreshReceiptCount() {
        do {
            receiptCount = try owner.openingReceipts.snapshot().filter { receipt in
                guard let context = MovieNightReminderOpeningContext(requestID: receipt.requestID,
                    payload: receipt.payload) else { return false }
                return owner.permitsReminderPresentation(context)
            }.count
        } catch {
            receiptCount = -1
        }
    }

    private func refreshDesiredCount() {
        desiredCount = (try? preferences.snapshot().filter {
            $0.leadTime != .off && $0.endReason == nil
        }.count) ?? -1
    }
}
#endif
