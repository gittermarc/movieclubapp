import Foundation

/// Bounded, memory-only local avatar variants. The key includes the source
/// root, group, member, avatarVersion and normalized physical dimensions.
actor MemberAvatarImageCache {
    static let shared = MemberAvatarImageCache()

    private nonisolated struct Flight {
        let id = UUID()
        let epoch: UInt64
        let task: Task<PreparedImageBitmap, Error>
    }

    private let read: @Sendable (URL) async throws -> Data
    private let preparer: any ImagePreparing
    private var prepared: PreparedImageMemoryCache
    private var flights: [PreparedImageKey: Flight] = [:]
    private var epoch: UInt64 = 0

    init(maximumBytes: Int = 8 * 1024 * 1024,
         preparer: any ImagePreparing = ImagePreparationWorker.shared,
         read: @escaping @Sendable (URL) async throws -> Data = { try await MemberAvatarFileReader.shared.read($0) }) {
        self.read = read
        self.preparer = preparer
        prepared = PreparedImageMemoryCache(maximumBytes: maximumBytes)
    }

    func image(for url: URL, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        guard MemberAvatarImageRequest.fileURL(from: url) != nil else { throw URLError(.badURL) }
        let key = PreparedImageKey(url: url, target: target)
        if let bitmap = prepared.value(for: key) { return bitmap }
        let flight: Flight
        if let existing = flights[key] {
            flight = existing
        } else {
            let read = read
            let preparer = preparer
            flight = Flight(epoch: epoch, task: Task {
                let data = try await read(url)
                try Task.checkCancellation()
                return try await preparer.prepare(data, target: target)
            })
            flights[key] = flight
        }
        do {
            let bitmap = try await flight.task.value
            guard epoch == flight.epoch else { throw CancellationError() }
            if flights[key]?.id == flight.id {
                prepared.insert(bitmap, for: key)
                flights[key] = nil
            }
            // A consumer never cancels another consumer's shared file read.
            try Task.checkCancellation()
            return bitmap
        } catch {
            if flights[key]?.id == flight.id { flights[key] = nil }
            if epoch != flight.epoch { throw CancellationError() }
            throw error
        }
    }

    func removeAll() {
        epoch &+= 1
        for flight in flights.values { flight.task.cancel() }
        flights.removeAll()
        prepared.removeAll()
    }
}
