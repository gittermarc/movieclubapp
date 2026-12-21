#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct CollectionExportShareItemTests {
    @Test(arguments: [CollectionExportFormat.json, .csv(.semicolon), .csv(.comma)])
    func onlyTheApprovedRepresentationIsDeliveredTwice(format: CollectionExportFormat) async throws {
        try await CollectionExportShareRig.check(format: format) { rig in
            let opening = rig.opening
            let generation = opening.generation
            let preview = try #require(opening.preview)
            let prepared = opening.preparationLifetimeProbe()
            #expect(prepared())
            #expect(preview.format == format)
            #expect(opening.file(generation: generation) == nil)
            #expect(rig.factories == 0 && rig.handoff.activeSessionID == nil)
            rig.tap()
            let sheet = try await rig.mounted()
            let file = try #require(opening.file(generation: generation))
            #expect(file.byteCount == preview.byteCount && file.separator == format.separator)
            let provider = try sheet.provider()
            let type = format == .json ? UTType.json.identifier : UTType.commaSeparatedText.identifier
            let suffix = format == .json ? "json" : "csv"
            #expect(provider.suggestedName == "TMC-Sammlung-20260930-120000Z." + suffix)
            #expect(provider.registeredTypeIdentifiers == [type])
            #expect(!provider.hasItemConformingToTypeIdentifier(UTType.url.identifier))
            #expect(!provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier))
            #expect(!provider.hasItemConformingToTypeIdentifier(UTType.image.identifier))

            let first = CollectionExportShareRead(provider, type: type)
            try await first.expect(file.data)
            let second = CollectionExportShareRead(provider, type: type)
            try await second.expect(file.data)
            #expect(opening.preview == preview && opening.generation == generation)
            #expect(rig.factories == 1 && rig.writes.value == 1)

            sheet.events.complete(.finished)
            try await CollectionExportShareRead(provider, type: type).expect(nil)
            #expect(rig.handoff.activeSessionID != nil)
            sheet.remove()
            #expect(rig.handoff.activeSessionID == nil && !opening.share.busy)
            #expect(opening.share.outcome == .finished)
            #expect(opening.state == .initial && opening.preview == nil)
            #expect(opening.format == .json && opening.options == CollectionExportOptions())
            #expect(opening.generation != generation && !opening.isConfirmed)
            #expect(opening.file(generation: generation) == nil)
            #expect(!prepared())
            try await CollectionExportShareRead(provider, type: type).expect(nil)
        }
    }

    @Test func aQueuedRequestCannotOutliveThePreviewEvenIfIdenticalBytesReturn() async throws {
        try await CollectionExportShareRig.check { rig in
            let opening = rig.opening
            let old = opening.generation
            rig.tap()
            let sheet = try await rig.mounted()
            let file = try #require(opening.file(generation: old))
            let provider = try sheet.provider()
            let type = UTType.json.identifier
            let queued = CollectionExportShareRead(provider, type: type)
            opening.discard(generation: old)
            try await queued.expect(nil)
            sheet.remove()
            try await rig.prepare(.json)
            #expect(opening.generation != old)
            rig.start(anchor: rig.anchor(), generation: old)
            #expect(rig.handoff.activeSessionID == nil && !opening.isConfirmed)
            rig.tap()
            let next = try await rig.mounted(1)
            let nextProvider = try next.provider()
            try await CollectionExportShareRead(nextProvider, type: type).expect(file.data)
            try await CollectionExportShareRead(provider, type: type).expect(nil)
            #expect(rig.writes.value == 2 && rig.factories == 2)
            next.remove()
        }
    }

    @Test func environmentFactoryAndProviderRefuseLiveUseInsideTheTestHost() async throws {
        try #require(DataSafetyRuntime.requiresIsolation && !DataSafetyRuntime.allowsLiveServices)
        let defaultPresenter = EnvironmentValues().collectionExportSharePresenter
        #expect(defaultPresenter == nil)
        #expect(CollectionExportSharePresenter.liveIfPermitted == nil)
        try await CollectionExportShareRig.check { rig in
            let opening = rig.opening
            let guarded = CollectionExportSharePresenter.guardedSystem(rig.presenter.make)
            opening.share.start(opening: opening, generation: opening.generation,
                                anchor: rig.anchor(), handoff: rig.handoff, presenter: guarded)
            try await dataSafetyEventually("Die gesperrte Systemübergabe muss freigeben.") {
                rig.handoff.activeSessionID == nil
            }
            #expect(rig.factories == 0 && !opening.share.busy)
            #expect(opening.share.outcome == .failed && opening.preview != nil)
            rig.tap()
            let sheet = try await rig.mounted()
            let refused = try sheet.provider(requireLive: true)
            try await CollectionExportShareRead(refused, type: UTType.json.identifier).expect(nil)
            let preview = try #require(opening.preview)
            let fetches = TestEventCounter()
            let live = CollectionExportShareItem(preview: preview, live: true) {
                fetches.increment()
                return Data([1])
            }
            let protected = try #require(live.providers(requireLive: true).first)
            try await CollectionExportShareRead(protected, type: UTType.json.identifier).expect(nil)
            #expect(fetches.value == 0)
            sheet.remove()
        }
    }

    @Test(arguments: [AppShellUITestExportScenario.clubJSON, .clubSemicolon, .clubComma, .minimal, .personal, .retry])
    func shellReferenceMatchesTheSeedThroughTheRegisteredRepresentation(
        scenario: AppShellUITestExportScenario
    ) async throws {
        try await checkReference(scenario)
    }

    @Test(arguments: [AppShellUITestExportScenario.restrictCSV, .groupB])
    func restrictedAndSecondGroupReferencesUseTheirOwnBytes(scenario: AppShellUITestExportScenario) async throws {
        try await checkReference(scenario)
    }

    private func checkReference(_ scenario: AppShellUITestExportScenario) async throws {
        let group = scenario == .groupB ? AppShellUITestFixture.groupB : YearInReviewHistory.group
        let stores = try CollectionExportTestStores(groupID: group)
        defer { try? stores.resources.dispose() }
        let persistence = stores.resources.persistence
        let receiver = AppShellUITestExportReceiver.makeIfRequested()
        #expect(receiver == nil)
        try AppShellUITestExportData.prepare(root: stores.resources.rootURL, persistence: persistence, groups: [group])
        await stores.groups.refresh()
        let watched = try persistence.loadMoviesStrict(groupId: group)
        let backlog = try persistence.loadBacklogMoviesStrict(groupId: group)
        stores.publish(watched: watched, backlog: backlog, members: persistence.loadUsers(groupId: group))
        stores.users.selectedUser = AppShellUITestExportData.a
        let rig = try CollectionExportShareRig(stores)
        defer { rig.close() }
        let opening = rig.opening
        switch scenario {
        case .minimal: break
        case .personal:
            let mine = CollectionExportOptions(movies: .watched, ratings: .mine, reviewerNames: true)
            opening.configure(options: mine, format: .csv(.comma), generation: opening.generation)
        case .restrictCSV:
            let restricted = CollectionExportOptions(movies: .both, ratings: .all, backlogDecision: .exclude)
            opening.configure(options: restricted, format: .csv(.semicolon), generation: opening.generation)
        case .clubJSON, .clubSemicolon, .clubComma, .retry, .groupB:
            let format: CollectionExportFormat
            if scenario == .clubComma { format = .csv(.comma) }
            else if scenario == .clubSemicolon { format = .csv(.semicolon) }
            else { format = .json }
            opening.configure(options: CollectionExportRevocation.sensitive, format: format,
                              generation: opening.generation)
        }
        opening.prepare(generation: opening.generation)
        await opening.task?.value
        let preview = try #require(opening.preview)
        if scenario == .restrictCSV {
            #expect(preview.ratingCount == 19 && preview.csvDataRows == 22)
            #expect(preview.includedFields.isEmpty && preview.excludedBacklogRatings)
        } else if scenario == .groupB {
            #expect(preview.watchedCount == 1 && preview.backlogCount == 1)
            #expect(preview.ratingCount == 2 && preview.filmsWithRatings == 2)
        }
        let reference = try await scenario.expectedFile()
        #expect(preview.byteCount == reference.byteCount)
        rig.tap()
        let sheet = try await rig.mounted()
        let provider = try sheet.provider()
        #expect(provider.suggestedName == scenario.filename)
        #expect(provider.registeredTypeIdentifiers == [scenario.typeIdentifier])
        try await CollectionExportShareRead(provider, type: scenario.typeIdentifier).expect(reference.data)
        sheet.remove()
    }
}
#endif
