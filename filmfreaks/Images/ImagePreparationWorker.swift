import Foundation
import ImageIO

/// A serial, non-main executor also bounds simultaneous image decoding.
actor ImagePreparationWorker: ImagePreparing {
    static let shared = ImagePreparationWorker()

    func prepare(_ data: Data, target: ImagePixelSize) throws -> PreparedImageBitmap {
        try Task.checkCancellation()
        let readOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, readOptions),
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = (properties[kCGImagePropertyPixelWidth] as? NSNumber)?.doubleValue,
              let height = (properties[kCGImagePropertyPixelHeight] as? NSNumber)?.doubleValue,
              width.isFinite, height.isFinite, width > 0, height > 0 else {
            throw URLError(.cannotDecodeContentData)
        }
        let orientation = (properties[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
        let swapsAxes = (5...8).contains(orientation)
        let orientedWidth = swapsAxes ? height : width
        let orientedHeight = swapsAxes ? width : height
        let factor = min(1, Double(target.width) / orientedWidth, Double(target.height) / orientedHeight)
        let longest = max(1, Int((max(orientedWidth, orientedHeight) * factor).rounded(.down)))
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: longest,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw URLError(.cannotDecodeContentData)
        }
        try Task.checkCancellation()
        return PreparedImageBitmap(image: image)
    }
}
