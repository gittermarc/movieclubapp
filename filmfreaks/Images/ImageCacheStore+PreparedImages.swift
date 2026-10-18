import Foundation

extension ImageCacheStore {
    func preparedImage(for url: URL, target: ImagePixelSize) async throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        try source.checkAccess()
        let key = PreparedImageKey(url: url, target: target)
        if let value = prepared.value(for: key) { return value }
        let flight: BitmapFlight
        if let current = bitmapFlights[key] {
            flight = current
        } else {
            let preparer = preparer
            flight = BitmapFlight(epoch: epoch, task: Task {
                let data = try await self.data(for: url)
                try Task.checkCancellation()
                return try await preparer.prepare(data, target: target)
            })
            bitmapFlights[key] = flight
        }
        do {
            let bitmap = try await flight.task.value
            guard epoch == flight.epoch else { throw CancellationError() }
            if bitmapFlights[key]?.id == flight.id {
                prepared.insert(bitmap, for: key)
                bitmapFlights[key] = nil
            }
            try Task.checkCancellation()
            return bitmap
        } catch {
            if bitmapFlights[key]?.id == flight.id { bitmapFlights[key] = nil }
            if epoch != flight.epoch { throw CancellationError() }
            throw error
        }
    }
}
