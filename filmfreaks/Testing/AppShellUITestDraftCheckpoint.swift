#if DEBUG
import Foundation

/// The isolated refresh and held-cleanup editors use the existing serial draft
/// queue, with the same file access and injected failures.
nonisolated struct AppShellUITestDraftCheckpoint: RatingDraftFileAccess {
    let base: any RatingDraftFileAccess
    let checkingRebase: Bool
    let report: @Sendable (String) -> Void

    init(base: any RatingDraftFileAccess, checkingRebase: Bool = false,
         report: @escaping @Sendable (String) -> Void) {
        self.base = base
        self.checkingRebase = checkingRebase
        self.report = report
    }

    func draftEntry(at url: URL) throws -> RatingDraftPathEntry {
        try measure("path") { try base.draftEntry(at: url) }
    }

    func readDataIfPresent(at url: URL) throws -> Data? {
        try measure("read") { try base.readDataIfPresent(at: url) }
    }

    func writeDataAtomically(_ data: Data, to url: URL) throws {
        try measure("write") { try base.writeDataAtomically(data, to: url) }
        let state = try measure("verify") {
            guard let stored = try base.readDataIfPresent(at: url), stored == data else {
                throw CocoaError(.fileReadCorruptFile)
            }
            guard checkingRebase else { return "verified" }
            let draft = try JSONDecoder().decode(RatingDraft.self, from: stored)
            return draft.baseline == nil ? "unsubmitted" : "rebased"
        }
        report(state)
    }

    func removeFileIfPresent(at url: URL) throws {
        try measure("remove") { try base.removeFileIfPresent(at: url) }
        if checkingRebase { report("removed") }
    }

    private func measure<T>(_ phase: String, _ operation: () throws -> T) throws -> T {
        do {
            return try operation()
        } catch {
            // Never forward localized text, contents, URLs or userInfo to XCTest.
            let failure = error as NSError
            let cause = failure.userInfo[NSUnderlyingErrorKey] as? NSError
            let detail = cause.map { "/\(Self.code($0))" } ?? ""
            report("\(phase)/\(Self.code(failure))\(detail)")
            throw error
        }
    }

    private static func code(_ error: NSError) -> String {
        switch error.domain {
        case NSCocoaErrorDomain: return "cocoa-\(error.code)"
        case NSPOSIXErrorDomain: return "posix-\(error.code)"
        default: return "other-\(error.code)"
        }
    }
}
#endif
