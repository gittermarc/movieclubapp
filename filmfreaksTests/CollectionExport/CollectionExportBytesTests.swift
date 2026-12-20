#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

struct CollectionExportBytesTests {
    private enum SyntheticFailure: Error {
        case privateValue(String)
    }

    @Test func preflightStopsBeforeStartingAnOversizedWrite() {
        var passes = 0
        #expect(throws: CollectionExportFileError.byteLimitExceeded) {
            _ = try CollectionExportBytes.build(format: .json, byteLimit: 9) { output in
                passes += 1
                try output.jsonText("\u{0}\u{0}")
            }
        }
        #expect(passes == 1)
    }

    @Test func encodingErrorsCannotReturnPartialBytesOrForwardPrivateDetails() {
        var passes = 0
        #expect(throws: CollectionExportFileError.encodingFailed) {
            _ = try CollectionExportBytes.build(format: .json, byteLimit: 16_384) { output in
                passes += 1
                try output.jsonText(String(repeating: "A", count: 8_192))
                if passes == 2 { throw SyntheticFailure.privateValue("PRIVATE-CONTENT") }
            }
        }
        #expect(passes == 2)
    }

    @Test func emptyShortAndOverlongSecondPassCannotPublish() {
        for second in ["", "1", "123"] {
            var passes = 0
            #expect(throws: CollectionExportFileError.encodingFailed) {
                _ = try CollectionExportBytes.build(format: .json, byteLimit: 64) { output in
                    passes += 1
                    try output.writeASCII(passes == 1 ? "12" : second)
                }
            }
            #expect(passes == 2)
        }
    }

    @Test(arguments: [1, 2])
    func cancellingDuringALongFieldStopsInsideThatPass(pass: Int) async {
        let job = Task { () -> Bool in
            var current = 0
            var reachedEnd = false
            do {
                _ = try CollectionExportBytes.build(format: .json, byteLimit: 16_384) { output in
                    current += 1
                    if current == pass { Self.cancelCurrentJob() }
                    try output.jsonText(String(repeating: "🎬", count: 3_000))
                    if current == pass { reachedEnd = true }
                }
            } catch CollectionExportFileError.cancelled {
                return current == pass && !reachedEnd
            } catch {
                return false
            }
            return false
        }
        let stopped = await job.value
        #expect(stopped)
    }

    @Test func cancellationAfterTheFinalByteStillBlocksPublication() async {
        let job = Task { () -> Bool in
            var passes = 0
            do {
                _ = try CollectionExportBytes.build(format: .json, byteLimit: 2) { output in
                    passes += 1
                    try output.writeASCII("{}")
                    if passes == 2 { Self.cancelCurrentJob() }
                }
            } catch CollectionExportFileError.cancelled {
                return passes == 2
            } catch {
                return false
            }
            return false
        }
        let stopped = await job.value
        #expect(stopped)
    }

    // Called only inside the child task. No handle escapes this synchronous scope.
    private static func cancelCurrentJob() {
        withUnsafeCurrentTask { task in
            if let task { task.cancel() }
        }
    }
}
#endif
