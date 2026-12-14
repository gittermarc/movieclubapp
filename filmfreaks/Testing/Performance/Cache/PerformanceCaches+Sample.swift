#if DEBUG
import Foundation
import CoreGraphics
import Dispatch

extension PerformanceCaches {
    /// Two bounded sequential batches. Neither the UI's poster traffic nor
    /// preparation calls contribute to the two logical source counters.
    func sample(warm: Bool) async throws -> [String: Double] {
        let expected = try begin(warm: warm)
        let imageBefore = await source.imageSourceCalls
        let detailsBefore = await source.metadataSourceCalls
        guard let target = ImagePixelSize(pixelsWide: 192, pixelsHigh: 288) else {
            throw Failure.invalidBitmap
        }
        var images: [PreparedImageBitmap] = []
        images.reserveCapacity(source.probes.count)
        let imageStart = DispatchTime.now()
        for key in source.probes {
            guard case .bitmap(let bitmap) = try await imageClient.load(key, target) else {
                throw Failure.invalidBitmap
            }
            images.append(bitmap)
        }
        let imageMS = elapsedMS(imageStart)
        // ImageIO constrains the longest edge and can round the other edge.
        guard images.allSatisfy({ bitmap in
            abs(bitmap.image.width - target.width) <= 1 && abs(bitmap.image.height - target.height) <= 1
        }) else {
            throw Failure.invalidBitmap
        }
        // Keep the first CGImages alive for the identity comparison. This
        // distinguishes decoded RAM hits from redecoding the raw byte cache.
        let hits = zip(images, bitmaps).filter { $0.0.image === $0.1.image }.count
        guard hits == (warm ? source.probes.count : 0) else { throw Failure.invalidBitmap }

        // TMDbMetadataRepository has no in-memory details cache. Even the
        // second pass performs a real file read and payload decode per item.
        let metadataStart = DispatchTime.now()
        for id in source.movieIDs {
            let result = try await metadata.metadataResult(for: id, profile: .quickAdd)
            guard result.response.details.id == id, result.freshness == .fresh,
                  result.response.details.credits?.cast.count == 8 else { throw Failure.invalidDetails }
        }
        let metadataMS = elapsedMS(metadataStart)
        let imageCalls = await source.imageSourceCalls - imageBefore
        let metadataCalls = await source.metadataSourceCalls - detailsBefore
        guard imageCalls == expected, metadataCalls == expected else {
            throw Failure.unexpectedSourceCalls
        }
        finish(warm: warm, images: images)
        return ["imageMS": imageMS, "imageSourceCalls": Double(imageCalls), "imageRAMHits": Double(hits),
                "metadataMS": metadataMS, "metadataSourceCalls": Double(metadataCalls)]
    }

    private func elapsedMS(_ start: DispatchTime) -> Double {
        Double(DispatchTime.now().uptimeNanoseconds - start.uptimeNanoseconds) / 1_000_000
    }
}
#endif
