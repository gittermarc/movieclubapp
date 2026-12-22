import Foundation

/// Only for the local ImageIO encoder's opaque, eight-bit sRGB ticket.
/// Preserve the compressed pixels and their checksums, never ancillary
/// properties supplied by the encoder. This is not a colour converter.
nonisolated enum YearInReviewCardPNG {
    private typealias Failure = YearInReviewPreviewError
    private static let signature: [UInt8] = [137, 80, 78, 71, 13, 10, 26, 10]
    // Length, "sRGB", perceptual intent (0), then the PNG CRC for those five bytes.
    private static let color: [UInt8] = [0, 0, 0, 1, 115, 82, 71, 66, 0, 174, 206, 28, 233]

    static func fromLocalRaster(_ data: Data, geometry: YearInReviewCardGeometry) throws -> Data {
        var result = Data()
        try inspect(data, geometry: geometry, strict: false) { result.append($0) }
        guard result.count <= geometry.maxPNGBytes else { throw Failure.unavailable }
        return result
    }

    /// Also enforce the boundary for injected renderers, before decoding.
    static func checkForPreview(_ data: Data, geometry: YearInReviewCardGeometry) throws {
        try inspect(data, geometry: geometry, strict: true) { _ in }
    }

    private static func inspect(_ data: Data, geometry: YearInReviewCardGeometry,
                                strict: Bool, write: (Data) -> Void) throws {
        try Task.checkCancellation()
        guard data.count <= geometry.maxPNGBytes, data.count >= 57,
              data.starts(with: signature) else { throw Failure.unavailable }
        let first = data.startIndex + signature.count
        func number(_ offset: Int) -> Int {
            data[offset..<(offset + 4)].reduce(0) { $0 * 256 + Int($1) }
        }
        guard number(first) == 13,
              data[(first + 4)..<(first + 8)].elementsEqual("IHDR".utf8),
              number(first + 8) == geometry.width, number(first + 12) == geometry.height,
              data[first + 16] == 8, data[first + 17] == 2,
              data[first + 18] == 0, data[first + 19] == 0, data[first + 20] <= 1 else {
            throw Failure.unavailable
        }
        var index = first + 25
        if strict {
            guard data.suffix(from: index).starts(with: color) else { throw Failure.unavailable }
            index += color.count
        } else {
            write(data[..<index])
            write(Data(color))
        }
        var pixels = false
        while data.endIndex - index >= 12 {
            try Task.checkCancellation()
            let size = number(index)
            guard size <= data.endIndex - index - 12 else { throw Failure.unavailable }
            let end = index + size + 12
            let type = data[(index + 4)..<(index + 8)]
            if type.elementsEqual("IDAT".utf8) {
                if size > 0 { pixels = true }
                if !strict { write(data[index..<end]) }
            } else if type.elementsEqual("IEND".utf8) {
                guard pixels, size == 0, end == data.endIndex else { throw Failure.unavailable }
                if !strict { write(data[index..<end]) }
                return
            } else {
                // Discard only optional chunks from this single, opaque raster.
                // Never flatten transparency, animation or unknown critical data.
                guard !strict, data[index + 4] & 0x20 != 0, !type.elementsEqual("tRNS".utf8),
                      !type.elementsEqual("acTL".utf8), !type.elementsEqual("fcTL".utf8),
                      !type.elementsEqual("fdAT".utf8) else { throw Failure.unavailable }
            }
            index = end
        }
        throw Failure.unavailable
    }
}
