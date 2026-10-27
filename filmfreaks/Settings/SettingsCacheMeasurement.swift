/// File bytes observed in the two disposable cache directories, never app/RAM usage.
nonisolated struct SettingsCacheMeasurement: Equatable, Sendable {
    nonisolated enum Status: Equatable, Sendable {
        case complete
        case partial
        case failed
    }

    let bytes: Int
    let status: Status
    let failedReads: Int

    init(bytes: Int, status: Status, failedReads: Int = 0) {
        self.bytes = bytes
        self.status = status
        self.failedReads = failedReads
    }

    static func complete(bytes: Int) -> Self {
        Self(bytes: bytes, status: .complete)
    }

    static var failed: Self {
        Self(bytes: 0, status: .failed, failedReads: 1)
    }
}
