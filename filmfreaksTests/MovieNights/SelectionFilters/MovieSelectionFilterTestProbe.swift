import Foundation
@testable import filmfreaks

actor MovieSelectionFilterTestProbe {
    private(set) var networkCalls = 0
    private(set) var readIDs: [Int] = []
    private var held: Bool
    private var started = false
    private var starts: [CheckedContinuation<Void, Never>] = []
    private var releases: [CheckedContinuation<Void, Never>] = []

    init(held: Bool = false) { self.held = held }
    func network() { networkCalls += 1 }
    func recordRead(_ id: Int) { readIDs.append(id) }
    func read(_ id: Int) async -> MovieSelectionCachedDetails {
        readIDs.append(id)
        started = true
        let waiting = starts
        starts.removeAll()
        for waiter in waiting { waiter.resume() }
        if held { await withCheckedContinuation { releases.append($0) } }
        return .init(genreIDs: [18], runtimeMinutes: 120, status: .fresh)
    }
    func waitUntilStarted() async {
        if started { return }
        await withCheckedContinuation { starts.append($0) }
    }
    func release() {
        held = false
        let waiting = releases
        releases.removeAll()
        for waiter in waiting { waiter.resume() }
    }
}
