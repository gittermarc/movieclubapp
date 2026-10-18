import Foundation
import CoreGraphics

/// ImageIO creates this immutable CGImage. No mutable pixel buffer or UIKit
/// object crosses the actor boundary; the wrapper only exposes immutable data.
nonisolated struct PreparedImageBitmap: @unchecked Sendable {
    let image: CGImage

    var byteCost: Int {
        let product = image.bytesPerRow.multipliedReportingOverflow(by: image.height)
        return product.overflow ? Int.max : product.partialValue
    }
}

nonisolated protocol ImagePreparing: Sendable {
    func prepare(_ data: Data, target: ImagePixelSize) async throws -> PreparedImageBitmap
}
