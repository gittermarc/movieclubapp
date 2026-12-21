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
    private let diskAccess: any ImageCacheDiskAccess
    private var diskInventory: ImageCacheDiskInventory
    private let directory: URL
    private var directoryReady = false
    let source: ImageDataSource
    let preparer: any ImagePreparing
    var epoch: UInt64 = 0
    private var inFlight: [URL: DataFlight] = [:]
    var bitmapFlights: [PreparedImageKey: BitmapFlight] = [:]
    var prepared: PreparedImageMemoryCache

    init(maxDiskBytes: Int = 250 * 1024 * 1024, directory: URL? = nil,
         source: ImageDataSource = .live, maxPreparedBytes: Int = 32 * 1024 * 1024,
         preparer: any ImagePreparing = ImagePreparationWorker.shared,
         diskAccess: any ImageCacheDiskAccess = LiveImageCacheDiskAccess(),
         now: @escaping @Sendable () -> Date = { Date() }) {
        self.diskAccess = diskAccess
        self.source = source
        self.preparer = preparer
        prepared = PreparedImageMemoryCache(maximumBytes: maxPreparedBytes)
        let resolvedDirectory: URL
        if let directory {
            resolvedDirectory = directory
        } else {
            let base = DataSafetyRuntime.requiresIsolation
                ? DataSafetyRuntime.makeIsolatedRoot(component: "images")
                : FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            resolvedDirectory = base.appendingPathComponent("ImageCacheStore", isDirectory: true)
        }
        self.directory = resolvedDirectory
        diskInventory = ImageCacheDiskInventory(directory: resolvedDirectory,
            maximumBytes: maxDiskBytes, access: diskAccess, now: now)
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
        if let data = try? diskAccess.read(from: file) {
            memory.setObject(data as NSData, forKey: key, cost: data.count)
            diskInventory.recordHit(file, bytes: data.count)
            return data
        }
        diskInventory.recordReadFailure(file)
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
                if diskInventory.store(data, at: file) == .failed { directoryReady = false }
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

    /// Only existing entries. A normal disk hit can trigger inventory, a
    /// timestamp write and eviction, so this path deliberately bypasses it.
    func localImageHit(for key: PreparedImageKey) throws -> CachedImageResult? {
        try Task.checkCancellation()
        try source.checkAccess()
        if let bitmap = prepared.value(for: key) { return .bitmap(bitmap) }
        if let data = memory.object(forKey: cacheKey(for: key.url) as NSString) {
            return .data(Data(referencing: data))
        }
        let file = fileURL(for: key.url)
        guard file.isFileURL, (try? diskAccess.entry(at: file)) != nil,
              let data = try? diskAccess.read(from: file) else { return nil }
        return .data(data)
    }

    func removeAll() async {
        epoch &+= 1
        for flight in inFlight.values { flight.task.cancel() }
        for flight in bitmapFlights.values { flight.task.cancel() }
        inFlight.removeAll()
        bitmapFlights.removeAll()
        prepared.removeAll()
        memory.removeAllObjects()
        // IO and index reset never suspend. No scan/delete from an older actor
        // turn can run after clear and mutate a newly written same-name file.
        try? diskAccess.remove(directory)
        diskInventory.reset()
        directoryReady = false
        ensureDirectory()
    }

    private func ensureDirectory() {
        guard !directoryReady else { return }
        do {
            try diskAccess.createDirectory(at: directory)
            directoryReady = true
        } catch {
            directoryReady = false
        }
    }

    private func cacheKey(for url: URL) -> String {
        SHA256.hash(data: Data(url.absoluteString.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    private func fileURL(for url: URL) -> URL {
        directory.appendingPathComponent(cacheKey(for: url) + ".img", isDirectory: false)
    }

    var diskStatistics: ImageCacheDiskStatistics { diskInventory.statistics }
    var knownDiskBytes: Int { diskInventory.totalBytes }
}
