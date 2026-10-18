import Foundation

nonisolated struct PreparedImageKey: Hashable, Sendable {
    let url: URL
    let target: ImagePixelSize
}

/// Actor-owned LRU with a strict decoded-byte budget.
nonisolated struct PreparedImageMemoryCache {
    private nonisolated struct Entry {
        let bitmap: PreparedImageBitmap
        var access: UInt64
    }

    let maximumBytes: Int
    private var entries: [PreparedImageKey: Entry] = [:]
    private var clock: UInt64 = 0
    private(set) var totalBytes = 0

    init(maximumBytes: Int) { self.maximumBytes = max(0, maximumBytes) }

    mutating func value(for key: PreparedImageKey) -> PreparedImageBitmap? {
        guard var entry = entries[key] else { return nil }
        clock &+= 1
        entry.access = clock
        entries[key] = entry
        return entry.bitmap
    }

    mutating func insert(_ bitmap: PreparedImageBitmap, for key: PreparedImageKey) {
        if let previous = entries.removeValue(forKey: key) { totalBytes -= previous.bitmap.byteCost }
        let cost = bitmap.byteCost
        guard cost > 0, cost <= maximumBytes else { return }
        while totalBytes > maximumBytes - cost || entries.count >= 150 {
            guard let oldest = entries.min(by: { $0.value.access < $1.value.access })?.key,
                  let removed = entries.removeValue(forKey: oldest) else { break }
            totalBytes -= removed.bitmap.byteCost
        }
        clock &+= 1
        entries[key] = Entry(bitmap: bitmap, access: clock)
        totalBytes += cost
    }

    mutating func removeAll() {
        entries.removeAll()
        totalBytes = 0
    }
}
