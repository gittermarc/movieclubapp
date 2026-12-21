#if targetEnvironment(simulator)
import Foundation
import Testing
@testable import filmfreaks

@MainActor
struct CollectionExportFormTests {
    @Test func fullChoiceOnlyGrantsNamesAndCommentsForTheNewAudience() {
        var form = CollectionExportForm(options: CollectionExportOptions(), format: .json, canChooseMine: true)
        #expect(form.canPrepare && !form.showsBacklogChoice)
        form.apply(.names)
        form.apply(.comments)
        #expect(form.options == CollectionExportOptions())
        form.apply(.locations)
        form.apply(.format(.csv(.comma)))
        form.apply(.ratings(.mine))
        form.apply(.backlog(.include))
        #expect(form.canPrepare)
        form.apply(.full)
        #expect(!form.canPrepare && form.showsBacklogChoice)
        #expect(form.options == CollectionExportOptions(ratings: .all, reviewerNames: true,
                                                       comments: true, locations: true))
        #expect(form.format == .csv(.comma))
        form.apply(.backlog(.exclude))
        form.apply(.comments)
        form.apply(.names)
        #expect(!form.options.comments && !form.options.reviewerNames && form.options.locations)
        form.apply(.full)
        #expect(form.canPrepare && form.options.backlogDecision == .exclude)
        form.apply(.movies(.backlog))
        #expect(!form.options.locations && !form.canPrepare)
        form.apply(.backlog(.exclude))
        #expect(form.canPrepare && !form.showsBacklogChoice && form.options.reducedToFilmsOnly)
        #expect(form.options.ratings == .none)
        #expect(!form.options.reviewerNames && !form.options.comments)
    }

    enum Profile: Sendable { case absent, former, duplicate, current }

    @Test(arguments: [Profile.absent, .former, .duplicate, .current])
    func personalChoiceRequiresOneCurrentMemberButAllIsIndependent(profile: Profile) async throws {
        let stores = try CollectionExportTestStores()
        defer { try? stores.resources.dispose() }
        await stores.groups.refresh()
        var members = CollectionExportHistory.members
        if profile == .duplicate { members.append(YearInReviewHistory.a) }
        stores.publish(watched: CollectionExportHistory.watched, members: members)
        switch profile {
        case .absent: stores.users.selectedUser = nil
        case .former: stores.users.selectedUser = CollectionExportHistory.former
        case .duplicate, .current: stores.users.selectedUser = YearInReviewHistory.a
        }
        let opening = stores.openExport()
        defer { opening.close() }
        let form = try #require(opening.form)
        #expect(form.canChooseMine == (profile == .current))
        opening.choose(.movies(.watched), generation: opening.generation)
        opening.choose(.ratings(.mine), generation: opening.generation)
        #expect(opening.options.ratings == (profile == .current ? .mine : .none))
        #expect(opening.task == nil)
        if profile == .current {
            opening.prepare(generation: opening.generation)
            await opening.task?.value
            #expect(opening.preview?.ratingCount == 9)
            #expect(opening.preview?.filmsWithRatings == 8)
            opening.discard(generation: opening.generation)
        }
        opening.choose(.ratings(.all), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let result = try #require(opening.preview)
        #expect(result.ratingCount == 19 && result.includedFields.isEmpty)
        #expect(!opening.isConfirmed)
        #expect(opening.form == nil)
    }

    @Test func explicitRetryPreservesTheSelectionAndNoStaleActionRestoresIt() async throws {
        let fixture = try await CollectionExportRaceSetup()
        defer { try? fixture.stores.resources.dispose() }
        let calls = TestEventCounter()
        let writer = CollectionExportWriter { document, format, limit in
            calls.increment()
            if calls.value == 1 { throw CollectionExportFileError.encodingFailed }
            return try await CollectionExportWriter.standard.encode(document, format, limit)
        }
        let opening = fixture.stores.openExport(writer: writer)
        defer { opening.close() }
        let old = opening.generation
        opening.choose(.full, generation: old)
        opening.choose(.backlog(.include), generation: old)
        #expect(opening.form?.canPrepare == false && opening.task == nil)
        opening.choose(.backlog(.include), generation: opening.generation)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.state == .failed(.encodingFailed))
        #expect(opening.preview == nil && calls.value == 1)
        #expect(opening.form?.canPrepare == true)
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        #expect(opening.preview?.ratingCount == 20 && calls.value == 2)
        fixture.stores.users.selectedUser = CollectionExportHistory.former
        #expect(opening.state == .unavailable)
        #expect(opening.form == nil && opening.preview == nil)
        opening.choose(.full, generation: opening.generation)
        #expect(opening.options == CollectionExportOptions())
    }
}
#endif
