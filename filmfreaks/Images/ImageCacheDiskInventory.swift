import Foundation

nonisolated struct ImageCacheDiskStatistics: Sendable {
    var fullInventories = 0
    var reconciliationReads = 0
    var deleteAttempts = 0
}

nonisolated enum ImageCacheDiskWriteResult: Equatable, Sendable {
    case skipped
    case written
    case failed
}

/// An ephemeral index, owned exclusively by ImageCacheStore. No method suspends.
/// A failed initial inventory disables writes until clear, rather than guessing
/// the byte total or repeatedly rescanning an unreadable directory.
nonisolated struct ImageCacheDiskInventory {
    private let directory: URL
    private let maximumBytes: Int
    private let access: any ImageCacheDiskAccess
    private let now: @Sendable () -> Date
    private var attemptedInventory = false
    private var inventoryAvailable = false
    private var entries: [URL: ImageCacheDiskEntry] = [:]
    private(set) var totalBytes = 0
    private(set) var statistics = ImageCacheDiskStatistics()

    init(directory: URL, maximumBytes: Int, access: any ImageCacheDiskAccess,
         now: @escaping @Sendable () -> Date) {
        self.directory = directory
        self.maximumBytes = max(0, maximumBytes)
        self.access = access
        self.now = now
    }

    mutating func recordHit(_ file: URL, bytes: Int) {
        guard maximumBytes > 0, bytes <= maximumBytes else { return }
        loadInventoryIfNeeded()
        guard inventoryAvailable else { return }
        let date = max(entries[file]?.date ?? .distantPast, now())
        replace(ImageCacheDiskEntry(file: file, bytes: bytes, date: date))
        try? access.touch(file, at: date)
        trimIfNeeded()
    }

    /// Disk admission and errors never decide whether RAM/network data is usable.
    mutating func store(_ data: Data, at file: URL) -> ImageCacheDiskWriteResult {
        guard maximumBytes > 0, data.count <= maximumBytes else { return .skipped }
        loadInventoryIfNeeded()
        guard inventoryAvailable else { return .skipped }
        do {
            try access.write(data, to: file)
        } catch {
            // Atomic-write failure confers no right to subtract an old entry.
            return .failed
        }
        let date = max(entries[file]?.date ?? .distantPast, now())
        replace(ImageCacheDiskEntry(file: file, bytes: data.count, date: date))
        try? access.touch(file, at: date)
        trimIfNeeded()
        return .written
    }

    mutating func recordReadFailure(_ file: URL) {
        // Only reconcile the one already-known path. Never restart an inventory.
        guard entries[file] != nil else { return }
        reconcile(file)
    }

    mutating func reset() {
        attemptedInventory = false
        inventoryAvailable = false
        entries.removeAll()
        totalBytes = 0
        // Work counters intentionally span epochs for deterministic evidence.
    }

    private mutating func loadInventoryIfNeeded() {
        guard !attemptedInventory else { return }
        attemptedInventory = true
        statistics.fullInventories += 1
        guard let files = try? access.inventory(in: directory) else { return }
        for entry in files { replace(entry) }
        inventoryAvailable = true
    }

    private mutating func replace(_ entry: ImageCacheDiskEntry) {
        totalBytes -= entries[entry.file]?.bytes ?? 0
        entries[entry.file] = entry
        totalBytes += entry.bytes
    }

    private mutating func forget(_ file: URL) {
        if let entry = entries.removeValue(forKey: file) { totalBytes -= entry.bytes }
    }

    private mutating func reconcile(_ file: URL) {
        statistics.reconciliationReads += 1
        do {
            if let actual = try access.entry(at: file) {
                // Keep a successful in-process hit even if persisting its date failed.
                let date = max(entries[file]?.date ?? .distantPast, actual.date)
                replace(ImageCacheDiskEntry(file: file, bytes: actual.bytes, date: date))
            } else {
                forget(file)
            }
        } catch {
            // Unknown is not absent. Keep all debt and end this bounded attempt.
        }
    }

    private mutating func trimIfNeeded() {
        guard totalBytes > maximumBytes else { return }
        // LRU by modification/last disk-use date, then lexical filename for ties.
        // Sorting known metadata performs no IO. Each candidate is tried once.
        let candidates = entries.values.sorted {
            if $0.date != $1.date { return $0.date < $1.date }
            return $0.file.lastPathComponent < $1.file.lastPathComponent
        }
        for entry in candidates {
            guard totalBytes > maximumBytes else { break }
            statistics.deleteAttempts += 1
            do {
                try access.remove(entry.file)
                forget(entry.file)
            } catch {
                // A missing external file may relieve debt only after confirmation.
                reconcile(entry.file)
            }
        }
    }
}
