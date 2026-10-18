#if DEBUG
import Foundation
import Combine

@MainActor
final class AppShellUITestAvatars: ObservableObject {
    @Published private(set) var state = "not-requested"
    @Published private(set) var identity = "none"
    @Published private(set) var url = "none"
    @Published private(set) var publications = 0
    @Published private(set) var reads = 0
    @Published private(set) var target = "none"

    lazy var source = AppShellUITestAvatarSource(
        scenario: AppShellUITestConfiguration.clubAvatarScenario ?? "missing",
        onRead: { [weak self] in self?.reads += 1 })
    private lazy var cache: MemberAvatarImageCache = {
        let source = source
        return MemberAvatarImageCache(read: { try await source.load($0) })
    }()

    lazy var client = MemberAvatarImageClient(fileURL: { member, group in
        GroupScopedStorage.memberAvatarURL(root: AppShellUITestConfiguration.rootURL,
                                          groupId: group, memberId: member)
    }, cache: cache, observe: { [weak self] request, phase in
        guard let self, let identity = request.identity, identity.contains("|activity-avatar|") else { return }
        self.state = phase.rawValue
        self.identity = identity
        self.url = request.url?.absoluteString ?? "none"
        self.target = request.target.map { "\($0.width)x\($0.height)" } ?? "none"
        if phase == .success || phase == .failure { self.publications += 1 }
    })
}

/// Deliberately non-cancellable local replies, for the same UI that runs in the
/// app. Neither the avatar source nor the poster fixture can contact a service.
actor AppShellUITestAvatarSource {
    private let scenario: String
    private let onRead: @MainActor @Sendable () -> Void
    private var released = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(scenario: String, onRead: @escaping @MainActor @Sendable () -> Void) {
        self.scenario = scenario
        self.onRead = onRead
    }

    func load(_ url: URL) async throws -> Data {
        await onRead()
        let values = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let group = values.first { $0.name == "group" }?.value
        let version = values.first { $0.name == "version" }?.value
        if scenario == "delayed", group == "shell-ui-group-a", version == "avatar-v1", !released {
            await withCheckedContinuation { waiters.append($0) }
        }
        if scenario == "failure" { throw CocoaError(.fileReadNoSuchFile) }
        if scenario == "corrupt" { return Data([1, 2, 3]) }
        return version == "avatar-v2" ? AppShellUITestAvatarData.green : AppShellUITestAvatarData.blue
    }

    func release() {
        released = true
        let pending = waiters
        waiters.removeAll()
        pending.forEach { $0.resume() }
    }
}

nonisolated enum AppShellUITestAvatarData {
    static let blue = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAIAAABt+uBvAAAApElEQVR4nO3QQQ0AIBDAsLOEJjTiDwd82aPJBCydtY8ezfeDeIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQD+7iStGs8CNGQoAAAAASUVORK5CYII=")!
    static let green = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAGAAAABgCAIAAABt+uBvAAAApElEQVR4nO3QQQ0AIBDAsNOELaRgGgd82aPJBCyddbYezfeDeIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQIDCAQIECBCgcIAAAQIEKBwgQIAAAQoHCBAgQD+7mPaiaAeYf7kAAAAASUVORK5CYII=")!
}
#endif
