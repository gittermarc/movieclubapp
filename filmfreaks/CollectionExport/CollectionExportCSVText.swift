import Foundation

nonisolated enum CollectionExportCSVText {
    static let marker = "TMC_TEXT|"

    /// Look at Unicode scalars, never trim, normalize or rebuild the original.
    /// Keep scanning after the first visible character to reject controls anywhere.
    static func requiresMarker(_ value: String, remaining: Int) throws -> Bool {
        var mark = value.isEmpty || value.utf8.starts(with: marker.utf8)
        var leading = !mark
        var scanned = 0
        for scalar in value.unicodeScalars {
            if scanned.isMultiple(of: 4_096) { try CollectionExportBytes.checkCancellation() }
            // Every scalar will cost at least one byte, even after escaping.
            guard scanned < remaining else { throw CollectionExportFileError.byteLimitExceeded }
            scanned += 1
            switch scalar.value {
            case 9, 10, 13:
                if leading { mark = true }
                leading = false
            case 0..<32, 127..<160:
                throw CollectionExportFileError.unsupportedCSVText
            default:
                guard leading else { continue }
                if isLeadingSpace(scalar) { continue }
                leading = false
                switch scalar.value {
                case 0x3D, 0x2B, 0x2D, 0x40, 0xFF1D, 0xFF0B, 0xFF0D, 0xFF20:
                    mark = true
                default:
                    break
                }
            }
        }
        return mark
    }

    private static func isLeadingSpace(_ scalar: Unicode.Scalar) -> Bool {
        let properties = scalar.properties
        if properties.isWhitespace || properties.isDefaultIgnorableCodePoint || scalar.value == 0x2800 {
            return true
        }
        switch properties.generalCategory {
        case .format, .nonspacingMark, .enclosingMark: return true
        default: return false
        }
    }
}
