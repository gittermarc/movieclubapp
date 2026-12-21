#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

/// Pure value checks with no stores, windows or persistence.
struct CollectionExportMatrixTests {
    private typealias Matrix = CollectionExportMatrix

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func rawChoicesRespectConsentAndDisabledFields(format: CollectionExportFormat) async throws {
        var blocked = 0
        var reduced = 0
        var released: [CollectionExportSelection] = []
        for input in Matrix.inputs {
            let options = input.options
            let reference = CollectionExportJSONFieldMatrix.expected(
                input.list, input.scope, input.decision, input.mask
            )
            let form = input.form(format)
            let noProfile = CollectionExportForm(options: options, format: format, canChooseMine: false)
            let needsProfile = reference?.selection.ratings == .mine
            #expect(form.options == options && form.format == format)
            #expect(form.canPrepare == (reference != nil))
            #expect(noProfile.canPrepare == (reference != nil && !needsProfile))
            let grant: CollectionExportSelection
            do {
                grant = try options.resolved()
            } catch CollectionExportProjectionError.backlogDecisionRequired {
                #expect(reference == nil && options.needsBacklogDecision)
                blocked += 1
                continue
            }
            let expected = try #require(reference)
            #expect(grant == expected.selection)
            let excluded = input.list != .watched && input.scope != .none && input.decision == .exclude
            #expect(options.excludedBacklogRatings == excluded)
            #expect(options.reducedToFilmsOnly == (excluded && input.list == .backlog))
            if options.reducedToFilmsOnly { reduced += 1 }
            let frozen = CollectionExportDocument(
                schemaVersion: 1, exportedAt: expected.exportedAt, timeZone: expected.timeZone,
                selection: grant, films: expected.films
            )
            let file = try await CollectionExportWriter.standard.encode(frozen, format, 65_536)
            try CollectionExportReferenceFile.check(file, format: format, frozen: frozen, expected: expected)
            released.append(grant)
        }
        let allowed = Matrix.selections.filter { Matrix.permits($0) }
        #expect(blocked == 32)
        #expect(reduced == 16)
        #expect(released.count == 184)
        #expect(allowed.count == 61)
        #expect(allowed.allSatisfy { released.contains($0) })
        #expect(released.allSatisfy { allowed.contains($0) })
    }

    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func inconsistentSelectionsFailAtBothFileBoundaries(format: CollectionExportFormat) async throws {
        var accepted = 0
        var rejected = 0
        for selection in Matrix.selections {
            // No rows can mask a missing permission check with a later content error.
            let empty = CollectionExportDocument(
                schemaVersion: 1, exportedAt: "2026-09-30T12:00:00.000Z",
                timeZone: "GMT", selection: selection, films: []
            )
            let permitted = Matrix.permits(selection)
            do {
                let file = try await CollectionExportWriter.standard.encode(empty, format, 65_536)
                #expect(permitted, "unexpected file \(selection)")
                switch format {
                case .json:
                    let result = try CollectionExportJSONReader.read(file.data)
                    #expect(result == empty)
                case .csv(let separator):
                    let delimiter: UInt8 = separator == .comma ? 44 : 59
                    let records = try CollectionExportCSVReader.rows(file.data, delimiter: delimiter)
                    #expect(records.isEmpty)
                }
                accepted += 1
            } catch CollectionExportFileError.encodingFailed {
                #expect(!permitted, "rejected \(selection)")
                rejected += 1
            }
        }
        #expect(accepted == 61)
        #expect(rejected == 83)
    }
}
#endif
