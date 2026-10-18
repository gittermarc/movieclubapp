import Foundation
@testable import filmfreaks

nonisolated enum ImageArtworkTestSupport {
    static let png = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAHgAAAC0CAIAAADQLH9KAAABWklEQVR4nO3QQQ2AQBDAwPOCD14oQAu60HgulqRMUgHNrOO8NdD6/OAngQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINutV6n0sDgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhVo0K1Ag24FGnQr0KBbgQbdCjToVqBBtwINuhXooTbuN4PZJRXdLQAAAABJRU5ErkJggg==")!
    static let url = URL(string: "https://local-image.invalid/poster.png")!
    static let target = ImagePixelSize(pixelsWide: 64, pixelsHigh: 96)!

    static func directory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("ClubArtwork-\(UUID().uuidString)", isDirectory: true)
    }
}

actor ImageArtworkTestSource {
    private let payload: Data
    private var held: Bool
    private var requests: [URL: Int] = [:]
    private var replies: [CheckedContinuation<Void, Never>] = []
    private var starts: [(URL, Int, CheckedContinuation<Void, Never>)] = []

    init(payload: Data = ImageArtworkTestSupport.png, held: Bool = false) {
        self.payload = payload
        self.held = held
    }

    func load(_ url: URL) async -> Data {
        requests[url, default: 0] += 1
        let ready = starts.filter { $0.0 == url && $0.1 <= requests[url, default: 0] }
        starts.removeAll { $0.0 == url && $0.1 <= requests[url, default: 0] }
        ready.forEach { $0.2.resume() }
        if held { await withCheckedContinuation { replies.append($0) } }
        return payload
    }

    func count(_ url: URL) -> Int { requests[url, default: 0] }

    func waitForRequests(_ count: Int, url: URL) async {
        if requests[url, default: 0] >= count { return }
        await withCheckedContinuation { starts.append((url, count, $0)) }
    }

    func release() {
        held = false
        let pending = replies
        replies.removeAll()
        pending.forEach { $0.resume() }
    }
}

// Keep the nonisolated protocol conformance separate from actor-isolated state.
// Both the injected value and the test's copy forward to the same actor.
nonisolated struct ImageArtworkTestPreparer: ImagePreparing {
    private let state: ImageArtworkTestPreparationState

    init(held: Bool = false, suppliedBitmap: PreparedImageBitmap? = nil) {
        state = ImageArtworkTestPreparationState(held: held, suppliedBitmap: suppliedBitmap)
    }

    var count: Int {
        get async { await state.count }
    }

    var preparedOnMainThread: Bool {
        get async { await state.preparedOnMainThread }
    }

    func prepare(_ data: Data, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try await state.prepare(data, target: target)
    }

    func waitUntilStarted() async {
        await state.waitUntilStarted()
    }

    func release() async {
        await state.release()
    }
}

private actor ImageArtworkTestPreparationState {
    private(set) var count = 0
    private(set) var preparedOnMainThread = false
    private var held: Bool
    private let suppliedBitmap: PreparedImageBitmap?
    private var started: [CheckedContinuation<Void, Never>] = []
    private var replies: [CheckedContinuation<Void, Never>] = []

    init(held: Bool = false, suppliedBitmap: PreparedImageBitmap? = nil) {
        self.held = held
        self.suppliedBitmap = suppliedBitmap
    }

    func prepare(_ data: Data, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        count += 1
        preparedOnMainThread = preparedOnMainThread || Thread.isMainThread
        let pending = started
        started.removeAll()
        pending.forEach { $0.resume() }
        if held { await withCheckedContinuation { replies.append($0) } }
        if let suppliedBitmap { return suppliedBitmap }
        return try await ImagePreparationWorker.shared.prepare(data, target: target)
    }

    func waitUntilStarted() async {
        if count > 0 { return }
        await withCheckedContinuation { started.append($0) }
    }

    func release() {
        held = false
        let pending = replies
        replies.removeAll()
        pending.forEach { $0.resume() }
    }
}
