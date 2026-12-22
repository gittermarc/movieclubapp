import CoreFoundation
import CoreGraphics
import CoreText
import Foundation

/// A measured Core Text line. The same shaped glyphs, including fallback
/// fonts, are drawn once. The ticket's layout coordinates start at the top.
nonisolated struct YearInReviewTicketLine: CustomDebugStringConvertible {
    let source: String
    let size: CGFloat
    let line: CTLine
    let bounds: CGRect
    var debugDescription: String { "YearInReviewTicketLine" }

    init?(_ text: String, size: CGFloat, line: CTLine, reserveFontHeight: Bool) {
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let advance = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, nil))
        let paths = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])
        let ink = CTLineGetImageBounds(line, nil)
        let actual = paths.union(ink)
        // Keep room for colour bitmap glyphs even when there is no outline.
        let box = CGRect(x: 0, y: -descent, width: advance, height: ascent + descent)
        let measured = reserveFontHeight || actual.isEmpty ? box.union(actual) : actual
        guard CTLineGetGlyphCount(line) > 0, measured.width > 0, measured.height > 0,
              measured.width.isFinite, measured.height.isFinite else { return nil }
        self.source = text
        self.size = size
        self.line = line
        bounds = measured.integral.insetBy(dx: -3, dy: -3)
    }
}

nonisolated enum YearInReviewTicketType {
    typealias Line = YearInReviewTicketLine
    static let available: CGFloat = 892

    static let display = "BebasNeue-Regular"
    static let italic = "PlayfairDisplay-Italic"
    static let bold = "DMSans-Bold"
    static let body = "DMSans-Regular"
    static let mono = "DMMono-Regular"

    private static func attributed(_ text: String, font: String, size: CGFloat,
                                   tracking: CGFloat = 0) -> NSAttributedString {
        let face = CTFontCreateWithName(font as CFString, size, nil)
        return NSAttributedString(string: text, attributes: [
            NSAttributedString.Key(kCTFontAttributeName as String): face,
            NSAttributedString.Key(kCTKernAttributeName as String): tracking,
            NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true
        ])
    }

    /// One heading with two typefaces. Keep its exact logical string and
    /// measure both runs together, including the italic year's overhang.
    static func heading(_ text: String, year: Int, height: CGFloat, accent: CGColor) throws -> Line {
        let suffix = String(year)
        guard text.hasSuffix(suffix) else { throw YearInReviewPreviewError.unavailable }
        let prefix = String(text.dropLast(suffix.count))
        for size in stride(from: CGFloat(150), through: 40, by: -2) {
            try Task.checkCancellation()
            let heading = NSMutableAttributedString(attributedString:
                attributed(prefix, font: display, size: size, tracking: 1.5))
            let date = NSAttributedString(string: suffix, attributes: [
                NSAttributedString.Key(kCTFontAttributeName as String):
                    CTFontCreateWithName(italic as CFString, size * 0.94, nil),
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): accent
            ])
            heading.append(date)
            let line = CTLineCreateWithAttributedString(heading as CFAttributedString)
            if hasVisibleGlyphs(line), let result = Line(text, size: size, line: line, reserveFontHeight: false),
               result.bounds.width <= available, result.bounds.height <= height { return result }
        }
        throw YearInReviewPreviewError.unavailable
    }

    /// Headers, counts and captions have a controlled vocabulary.
    static func single(_ text: String, size: CGFloat, width: CGFloat = available,
                       font: String = bold, tracking: CGFloat = 0,
                       height: CGFloat = .greatestFiniteMagnitude) throws -> Line {
        guard text.utf16.prefix(4097).count <= 4096 else { throw YearInReviewPreviewError.unavailable }
        for candidate in stride(from: size, through: 32, by: -2) {
            try Task.checkCancellation()
            let string = attributed(text, font: font, size: candidate, tracking: tracking)
            let shaped = CTLineCreateWithAttributedString(string as CFAttributedString)
            if hasVisibleGlyphs(shaped), let result = Line(text, size: candidate, line: shaped, reserveFontHeight: false),
               result.bounds.width <= width, result.bounds.height <= height { return result }
        }
        throw YearInReviewPreviewError.unavailable
    }

    /// Core Text prefers words. A long word may break at a complete character,
    /// never inside a joined emoji or a base letter with combining marks.
    static func wrap(_ text: String, size: CGFloat, limit: Int, width: CGFloat = available,
                     font: String = bold) throws -> [Line]? {
        // Bound shaping work even for a single pathological combining sequence.
        try Task.checkCancellation()
        guard size >= 32, width > 18, text.utf16.prefix(4097).count <= 4096,
              !text.unicodeScalars.contains(where: { $0.properties.generalCategory == .unassigned })
        else { return nil }
        let string = attributed(text, font: font, size: size)
        let setter = CTTypesetterCreateWithAttributedString(string as CFAttributedString)
        let measure = Double(width - 18)
        var lines: [Line] = []
        var start = 0
        while start < string.length {
            try Task.checkCancellation()
            guard lines.count < min(12, limit) else { return nil }
            let suggested = CTTypesetterSuggestLineBreak(setter, start, measure)
            let cluster = CTTypesetterSuggestClusterBreak(setter, start, measure)
            var length = suggested > 0 ? min(suggested, cluster) : cluster
            guard length > 0, length <= string.length - start else { return nil }
            let original = text as NSString
            let last = original.rangeOfComposedCharacterSequence(at: start + length - 1)
            if NSMaxRange(last) > start + length { length = last.location - start }
            guard length > 0 else { return nil }
            let range = CFRange(location: start, length: length)
            let shaped = CTTypesetterCreateLine(setter, range)
            let piece = original.substring(with: NSRange(location: start, length: length))
            guard hasVisibleGlyphs(shaped),
                  let result = Line(piece, size: size, line: shaped, reserveFontHeight: true),
                  result.bounds.width <= width else { return nil }
            lines.append(result)
            start += length
        }
        guard !lines.isEmpty, lines.map(\.source).joined().utf8.elementsEqual(text.utf8) else { return nil }
        return lines
    }

    /// Check the final runs after local fallback, not the coverage of the
    /// requested Latin face. A zero-width joiner must not reject an emoji.
    private static func hasVisibleGlyphs(_ line: CTLine) -> Bool {
        guard let runs = CTLineGetGlyphRuns(line) as NSArray as? [CTRun] else { return false }
        for run in runs {
            let attributes = CTRunGetAttributes(run) as NSDictionary
            guard let raw = attributes[kCTFontAttributeName as String],
                  CFGetTypeID(raw as CFTypeRef) == CTFontGetTypeID() else { return false }
            let font = raw as! CTFont
            let name = CTFontCopyPostScriptName(font) as String
            if name.lowercased().contains("lastresort"),
               CTRunGetTypographicBounds(run, CFRange(location: 0, length: 0), nil, nil, nil) > 0 {
                return false
            }
            for index in 0..<CTRunGetGlyphCount(run) {
                let part = CFRange(location: index, length: 1)
                var glyph: CGGlyph = 0
                CTRunGetGlyphs(run, part, &glyph)
                if glyph == 0, CTRunGetTypographicBounds(run, part, nil, nil, nil) > 0 { return false }
            }
        }
        return true
    }
}
