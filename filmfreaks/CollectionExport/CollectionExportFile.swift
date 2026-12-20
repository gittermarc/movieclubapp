import Foundation

nonisolated enum CollectionExportFileError: LocalizedError, Equatable, Sendable {
    case byteLimitExceeded
    case cancelled
    case encodingFailed
    case unsupportedCSVText

    var errorDescription: String? {
        guard self == .unsupportedCSVText else { return nil }
        return "Ein Text enthält Steuerzeichen, die CSV nicht zuverlässig übertragen kann. Wähle JSON, um den vollständigen Text zu erhalten."
    }
}

nonisolated enum CollectionExportFileFormat: String, Sendable {
    case json
    case csv
}

/// A finished file in memory. Only the bounded writer can publish one.
nonisolated struct CollectionExportFile: Equatable, Sendable {
    static let defaultByteLimit = 32 * 1_024 * 1_024

    let format: CollectionExportFileFormat
    let data: Data
    var byteCount: Int { data.count }
    var fileExtension: String { format.rawValue }
    var suggestedFilename: String { "Sammlung." + fileExtension }

    fileprivate init(format: CollectionExportFileFormat, data: Data) {
        self.format = format
        self.data = data
    }
}

/// Run the same synchronous encoder twice on one immutable input. Count before
/// reserving the file, then write in small blocks. No partial data escapes.
nonisolated struct CollectionExportBytes {
    private static let blockSize = 4_096
    private let limit: Int
    private let counting: Bool
    private var count = 0
    private var block: [UInt8] = []
    private var data = Data()

    /// Upper bound for an input scan. Only write(_:) charges actual output bytes.
    var remainingByteCount: Int { limit - count }

    private init(limit: Int, counting: Bool) {
        self.limit = limit
        self.counting = counting
        if !counting {
            data.reserveCapacity(limit)
            block.reserveCapacity(min(limit, Self.blockSize))
        }
    }

    static func build(
        format: CollectionExportFileFormat, byteLimit: Int,
        encode: (inout CollectionExportBytes) throws -> Void
    ) throws(CollectionExportFileError) -> CollectionExportFile {
        do {
            try checkCancellation()
            guard byteLimit > 0 else { throw CollectionExportFileError.byteLimitExceeded }
            var sizing = Self(limit: byteLimit, counting: true)
            try encode(&sizing)
            try checkCancellation()
            guard sizing.count > 0 else { throw CollectionExportFileError.encodingFailed }

            var output = Self(limit: sizing.count, counting: false)
            try encode(&output)
            try output.flush()
            guard output.data.count == sizing.count, output.data.count <= byteLimit else {
                throw CollectionExportFileError.encodingFailed
            }
            try checkCancellation()
            return CollectionExportFile(format: format, data: output.data)
        } catch let error as CollectionExportFileError {
            throw error
        } catch is CancellationError {
            throw .cancelled
        } catch {
            // An underlying error may contain a private value. Never forward it.
            throw .encodingFailed
        }
    }

    static func checkCancellation() throws {
        if Task.isCancelled { throw CollectionExportFileError.cancelled }
    }

    mutating func write(_ byte: UInt8) throws {
        guard count < limit else {
            if counting { throw CollectionExportFileError.byteLimitExceeded }
            throw CollectionExportFileError.encodingFailed
        }
        count += 1
        if !counting { block.append(byte) }
        if count.isMultiple(of: Self.blockSize) { try flush() }
    }

    mutating func writeASCII(_ token: String) throws {
        for byte in token.utf8 {
            guard byte < 128 else { throw CollectionExportFileError.encodingFailed }
            try write(byte)
        }
    }

    private mutating func flush() throws {
        try Self.checkCancellation()
        if !block.isEmpty {
            data.append(contentsOf: block)
            block.removeAll(keepingCapacity: true)
        }
    }
}
