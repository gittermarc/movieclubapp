#if DEBUG && targetEnvironment(simulator)
import Foundation
import Testing
import UniformTypeIdentifiers
@testable import filmfreaks

/// A mounted local host that intentionally keeps its callbacks and delays
/// the first read. Completion and dismissal can be driven independently.
@MainActor
final class YearInReviewShareProbe {
    @MainActor
    final class Sheet: YearInReviewSharePresentation {
        let item: YearInReviewShareItem
        let events: YearInReviewShareEvents
        private weak var probe: YearInReviewShareProbe?
        private(set) var dismissCount = 0
        var isAttached = false

        init(_ item: YearInReviewShareItem, _ events: YearInReviewShareEvents, probe: YearInReviewShareProbe) {
            self.item = item
            self.events = events
            self.probe = probe
        }

        func present() -> Bool {
            guard let probe, probe.attach, events.mayPresent() else { return false }
            isAttached = true
            probe.presentations.append(self)
            return true
        }

        func dismiss() { dismissCount += 1 }

        /// Retain the actual representation before interrupting the owner.
        /// Pulling it later must repeat the complete permission check.
        func pngProvider() throws -> NSItemProvider {
            let providers = item.providers(requireLive: false)
            try #require(providers.count == 1)
            let provider = try #require(providers.first)
            #expect(provider.registeredTypeIdentifiers == ["public.png"])
            #expect(provider.suggestedName == item.filename)
            return provider
        }
    }

    static func pullPNG(_ provider: NSItemProvider) async -> Data? {
        await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.png.identifier) { data, _ in
                continuation.resume(returning: data)
            }
        }
    }

    let handoff = AppRatingHandoffCoordinator()
    private(set) var presentations: [Sheet] = []
    private(set) var factoryCount = 0
    var attach = true
    var visible = true
    var occupied = false
    var foreground = true
    var prepare: (@MainActor () -> Void)?
    var sourceID = UUID()

    func anchor() -> YearInReviewShareAnchor {
        let original = sourceID
        return YearInReviewShareAnchor(handoff: handoff) { [weak self] mounted in
            guard let self, self.sourceID == original, self.visible else { return false }
            return mounted || (!self.occupied && self.foreground)
        }
    }

    var presenter: YearInReviewSharePresenter {
        YearInReviewSharePresenter { [weak self] item, events, _ in
            guard let self else { return nil }
            self.factoryCount += 1
            self.prepare?()
            return Sheet(item, events, probe: self)
        }
    }

    func tap(_ model: YearInReviewModel, cardID: UUID) {
        guard let action = model.previewControls(cardID: cardID).sharing else { return }
        action.session.start(action.ticket, anchor: anchor(), handoff: handoff, presenter: presenter)
    }

    func mounted(_ index: Int = 0) async throws -> Sheet {
        try await dataSafetyEventually("Die lokale Freigabe wurde nicht angezeigt.") {
            self.presentations.count > index
        }
        let sheet = try #require(presentations.dropFirst(index).first)
        return sheet
    }
}

@MainActor
extension YearInReviewModelSetup {
    func withSharePreview(_ perspective: YearInReviewPerspective = .club,
                          geometry: YearInReviewCardGeometry = .card,
                          check: @MainActor (YearInReviewModel, UUID, YearInReviewShareProbe) async throws -> Void) async throws {
        defer { rig.fixture.cleanup() }
        users.selectedUser = YearInReviewHistory.a
        let model = owner()
        defer { model.close() }
        model.start()
        _ = try await model.finishedSnapshot()
        if perspective == .personal { try await model.openPersonalYear() }
        let id = try model.chooseHistoryCardExtras(perspective)
        #expect(model.cardGeometry == .card)
        if geometry != .card { model.setCardGeometry(geometry, cardID: id) }
        model.expectIdlePreview()
        let visible = try await model.generateTestPreview(cardID: id)
        let action = try #require(model.previewControls(cardID: id).sharing)
        #expect(model.cardGeometry == geometry && visible.geometry == geometry)
        #expect(action.ticket.geometry == geometry)
        #expect(action.ticket.current(in: action.session) === visible)
        try await check(model, id, YearInReviewShareProbe())
    }
}
#endif
