import Foundation

extension ImageCacheStore {
    /// Capture before reading optional metadata from the same cache session.
    func localReadEpoch() throws -> UInt64 {
        try Task.checkCancellation()
        try source.checkAccess()
        return epoch
    }

    /// Try only the caller's ordered size variants. A miss or corrupt variant
    /// never starts or joins a download, even for an identical prepared key.
    func localPreparedImage(for urls: [URL], target: ImagePixelSize,
                            expectedEpoch: UInt64? = nil) async throws -> PreparedImageBitmap? {
        let initialEpoch = try localReadEpoch()
        if let expectedEpoch, expectedEpoch != initialEpoch { throw CancellationError() }
        var tried = Set<URL>()
        for url in urls {
            try Task.checkCancellation()
            guard tried.insert(url).inserted,
                  let hit = try localImageHit(for: PreparedImageKey(url: url, target: target)) else { continue }
            switch hit {
            case .bitmap(let bitmap):
                return bitmap
            case .data(let data):
                try Task.checkCancellation()
                let bitmap: PreparedImageBitmap?
                do {
                    bitmap = try await preparer.prepare(data, target: target)
                } catch is CancellationError {
                    throw CancellationError()
                } catch {
                    bitmap = nil
                }
                // A clear invalidates the entire lookup, including fallbacks.
                guard try localReadEpoch() == initialEpoch else { throw CancellationError() }
                if let bitmap { return bitmap }
            }
        }
        try Task.checkCancellation()
        return nil
    }
}
