import Foundation
@testable import filmfreaks

nonisolated enum MemberAvatarImageTestSupport {
    static let member = UUID(uuidString: "11111111-1111-4111-8111-111111111111")!
    static let root = FileManager.default.temporaryDirectory.appendingPathComponent("avatar-tests-\(UUID().uuidString)")

    static func url(group: String = "a", version: String = "v1", member: UUID = MemberAvatarImageTestSupport.member) -> URL {
        MemberAvatarImageRequest.url(fileURL: root.appendingPathComponent(member.uuidString + ".jpg"),
            groupId: group, memberId: member, version: version)!
    }
}

actor MemberAvatarImageTestReader {
    private let gate: SnapshotBuildTestGate?
    private(set) var count = 0
    private(set) var readOnMainThread = false

    init(gate: SnapshotBuildTestGate? = nil) { self.gate = gate }

    func read(_ url: URL) async -> Data {
        count += 1
        readOnMainThread = readOnMainThread || Thread.isMainThread
        if let gate { await gate.wait() }
        return ImageArtworkTestSupport.png
    }
}

actor MemberAvatarImageTestSequence {
    let first: SnapshotBuildTestGate
    let second: SnapshotBuildTestGate
    private(set) var count = 0

    init(first: SnapshotBuildTestGate, second: SnapshotBuildTestGate) {
        self.first = first
        self.second = second
    }

    func read(_ url: URL) async -> Data {
        count += 1
        if count == 1 { await first.wait() } else { await second.wait() }
        return ImageArtworkTestSupport.png
    }
}
