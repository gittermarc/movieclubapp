import Foundation
import CryptoKit

actor ImageCacheStore {
    static let shared = ImageCacheStore()

    nonisolated struct DataFlight {
        let id = UUID()
        let epoch: UInt64
        let task: Task<Data, Error>
    }

    nonisolated struct BitmapFlight {
        let id = UUID()
        let epoch: UInt64
        let task: Task<PreparedImageBitmap, Error>
    }

    private let memory = NSCache<NSString, NSData>()
    private let fm = FileManager.default
    private let directory: URL
    private let maxDiskBytes: Int
    private var directoryReady = false
    let source: ImageDataSource
    let preparer: any ImagePreparing
    var epoch: UInt64 = 0
    private var inFlight: [URL: DataFlight] = [:]
    var bitmapFlights: [PreparedImageKey: BitmapFlight] = [:]
    var prepared: PreparedImageMemoryCache

    init(maxDiskBytes: Int = 250 * 1024 * 1024, directory: URL? = nil,
         source: ImageDataSource = .live, maxPreparedBytes: Int = 32 * 1024 * 1024,
         preparer: any ImagePreparing = ImagePreparationWorker.shared) {
        self.maxDiskBytes = max(0, maxDiskBytes)
        self.source = source
        self.preparer = preparer
        prepared = PreparedImageMemoryCache(maximumBytes: maxPreparedBytes)
        if let directory {
            self.directory = directory
        } else {
            let base = DataSafetyRuntime.requiresIsolation
                ? DataSafetyRuntime.makeIsolatedRoot(component: "images")
                : FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            self.directory = base.appendingPathComponent("ImageCacheStore", isDirectory: true)
        }
        memory.totalCostLimit = 60 * 1024 * 1024
        memory.countLimit = 400
    }

    func data(for url: URL) async throws -> Data {
        try Task.checkCancellation()
        try source.checkAccess()
        ensureDirectory()
        let key = cacheKey(for: url) as NSString
        if let value = memory.object(forKey: key) { return Data(referencing: value) }
        let file = fileURL(for: url)
        if let data = try? Data(contentsOf: file, options: [.mappedIfSafe]) {
            memory.setObject(data as NSData, forKey: key, cost: data.count)
            try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: file.path)
            return data
        }
        let flight: DataFlight
        if let current = inFlight[url] {
            flight = current
        } else {
            let source = source
            flight = DataFlight(epoch: epoch, task: Task { try await source.load(url) })
            inFlight[url] = flight
        }
        do {
            let data = try await flight.task.value
            guard epoch == flight.epoch else { throw CancellationError() }
            if inFlight[url]?.id == flight.id {
                memory.setObject(data as NSData, forKey: key, cost: data.count)
                try? data.write(to: file, options: [.atomic])
                trimIfNeeded()
                inFlight[url] = nil
            }
            try Task.checkCancellation()
            return data
        } catch {
            if inFlight[url]?.id == flight.id { inFlight[url] = nil }
            if epoch != flight.epoch { throw CancellationError() }
            throw error
        }
    }

    func removeAll() async {
        epoch &+= 1
        for flight in inFlight.values { flight.task.cancel() }
        for flight in bitmapFlights.values { flight.task.cancel() }
        inFlight.removeAll()
        bitmapFlights.removeAll()
        prepared.removeAll()
        memory.removeAllObjects()
        try? fm.removeItem(at: directory)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        directoryReady = fm.fileExists(atPath: directory.path)
    }

    private func ensureDirectory() {
        guard !directoryReady else { return }
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        directoryReady = fm.fileExists(atPath: directory.path)
    }

    private func cacheKey(for url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func fileURL(for url: URL) -> URL {
        directory.appendingPathComponent(cacheKey(for: url) + ".img", isDirectory: false)
    }

    private func trimIfNeeded() {
        guard let files = try? fm.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey],
            options: [.skipsHiddenFiles]) else { return }
        let entries = files.map { file -> (url: URL, size: Int, date: Date) in
            let values = try? file.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
            return (file, values?.fileSize ?? 0, values?.contentModificationDate ?? .distantPast)
        }
        var excess = entries.reduce(0) { $0 + $1.size } - maxDiskBytes
        guard excess > 0 else { return }
        for entry in entries.sorted(by: { $0.date < $1.date }) where excess > 0 {
            try? fm.removeItem(at: entry.url)
            excess -= entry.size
        }
    }
}
