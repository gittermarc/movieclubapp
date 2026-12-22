import Combine
import Foundation

@MainActor
struct YearInReviewPreviewControls {
    let state: YearInReviewPreviewState
    let generate: () -> Void
    let discard: () -> Void
    var sharing: (ticket: YearInReviewShareTicket, session: YearInReviewShareSession)? = nil
    var cover: YearInReviewCoverControl? = nil
    var geometry: YearInReviewCardGeometry = .card
    var setGeometry: (YearInReviewCardGeometry) -> Void = { _ in }
}

/// One non-persistent slot per card session. Only this slot, never the PNG,
/// knows the window's current request. A new request always gets a fresh ID.
@MainActor
final class YearInReviewPreviewSession {
    let share = YearInReviewShareSession()
    var renderer = YearInReviewPreviewRenderer.local
    var version = YearInReviewPreviewVersion.current
    private(set) var controlID = UUID()
    var state = YearInReviewPreviewState.idle {
        didSet { controlID = UUID() }
    }
    var request: UUID?
    var motif: UUID?
    var read: YearInReviewCoverRead?
    var task: Task<Void, Never>?

    func reset() {
        share.invalidate()
        request = nil
        motif = nil
        task?.cancel()
        task = nil
        read?.cancel()
        read = nil
        state = .idle
    }
}

extension YearInReviewModel {
    private var preview: YearInReviewPreviewSession { cardSession.preview }

    var previewTask: Task<Void, Never>? { preview.task }

    var cardPreview: YearInReviewPreviewState {
        guard cardID != nil else { return .idle }
        return preview.state
    }

    func previewControls(cardID: UUID) -> YearInReviewPreviewControls {
        let current = self.cardID == cardID
        let revision = preview.controlID
        return YearInReviewPreviewControls(
            state: current ? preview.state : .idle,
            generate: { [weak self] in
                guard let self, self.preview.controlID == revision else { return }
                self.requestPreview(cardID: cardID)
            },
            discard: { [weak self] in
                guard let self, self.preview.controlID == revision else { return }
                self.discardPreview(cardID: cardID)
            },
            sharing: YearInReviewShareTicket(model: self, cardID: cardID).map { ($0, preview.share) },
            cover: current ? coverControl(cardID: cardID) : nil,
            geometry: current ? (cardGeometry ?? .card) : .card,
            setGeometry: { [weak self] value in
                guard current, let self, self.preview.controlID == revision else { return }
                self.setCardGeometry(value, cardID: cardID)
            }
        )
    }

    func configurePreview(_ renderer: YearInReviewPreviewRenderer, version: YearInReviewPreviewVersion = .current) {
        objectWillChange.send()
        cardSession.resetPreview()
        preview.renderer = renderer
        preview.version = version
    }

    func discardPreview(cardID: UUID) {
        guard contentForPreview(cardID) != nil else { return }
        objectWillChange.send()
        cardSession.resetPreview()
    }

    func requestPreview(cardID: UUID) {
        guard let content = contentForPreview(cardID), let geometry = cardGeometry,
              !cardSession.cover.lost else { return }
        switch preview.state {
        case .idle, .failed: break
        case .rendering, .ready: return
        }
        let renderer = preview.renderer
        objectWillChange.send()
        preview.state = .rendering
        let order = YearInReviewPreviewOrder(card: cardID, content: content, version: preview.version,
                                            geometry: geometry, control: preview.controlID,
                                            motif: cardSession.cover.revision)
        preview.request = order.request
        preview.motif = order.motif
        let read = order.read(for: self)
        preview.read = read
        preview.task = Task { @MainActor [weak self] in
            guard order.accepts(self) else { return }
            let outcome: YearInReviewPreviewState
            do {
                var cover: PreparedImageBitmap?
                if let read {
                    guard let self else { return }
                    cover = try await self.readCover(read)
                    guard order.accepts(self) else { return }
                }
                outcome = .ready(try await renderer.preview(content, version: order.version, cover: cover,
                                                            geometry: order.geometry))
            } catch {
                outcome = .failed(error as? YearInReviewPreviewError ?? .unavailable)
            }
            guard let self, order.accepts(self) else { return }
            self.objectWillChange.send()
            self.preview.task = nil
            self.preview.read = nil
            self.preview.state = outcome
        }
    }
}
