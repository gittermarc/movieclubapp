import Foundation

/// Admit the original title or omit the option entirely. In particular, never
/// join lines, strip directional controls or truncate a name to make it fit.
nonisolated enum YearInReviewCardTitle {
    static func isAllowed(_ title: String) -> Bool {
        let scalars = title.unicodeScalars
        guard let first = scalars.first, let last = scalars.last,
              !first.properties.isWhitespace, !last.properties.isWhitespace else { return false }

        var hasGlyph = false
        var adjacentGlyph = false
        var canJoin = false
        var canVary = false
        var requiresNextGlyph = false
        for scalar in scalars {
            let properties = scalar.properties
            // Keep meaningful joining inside a word or emoji sequence. A bare
            // joiner, repeated joiners or joiners next to whitespace are invalid.
            if scalar.value == 0x200C || scalar.value == 0x200D {
                guard adjacentGlyph, canJoin else { return false }
                requiresNextGlyph = true
                adjacentGlyph = false
                continue
            }
            if properties.isVariationSelector {
                guard adjacentGlyph, canVary else { return false }
                canVary = false
                continue
            }
            guard !properties.isDefaultIgnorableCodePoint, scalar.value != 0x2800,
                  scalar.value != 0xFFFD else { return false }
            switch properties.generalCategory {
            case .lineSeparator, .paragraphSeparator, .control, .format, .surrogate, .unassigned, .privateUse:
                return false
            case .spaceSeparator:
                guard !requiresNextGlyph else { return false }
                adjacentGlyph = false
            case .nonspacingMark, .enclosingMark, .spacingMark:
                guard adjacentGlyph else { return false }
            default:
                // Keep joining scripts and emoji intact. Avoid invisible
                // insertions in plain ASCII words or sequences of selectors.
                canJoin = !scalar.isASCII && (properties.isAlphabetic || properties.isEmoji)
                guard !requiresNextGlyph || canJoin else { return false }
                canVary = !scalar.isASCII || properties.isEmoji
                hasGlyph = true
                adjacentGlyph = true
                requiresNextGlyph = false
            }
        }
        return hasGlyph && !requiresNextGlyph
    }
}
