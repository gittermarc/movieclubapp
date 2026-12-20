import Combine
import Foundation

@MainActor
struct YearInReviewPreviewControls {
    let state: YearInReviewPreviewState
    let generate: () -> Void
    let discard: () -> Void
    var sharing: (ticket: YearInReviewShareTicket, session: YearInReviewShareSession)? = nil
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
    var task: Task<Void, Never>?

    func reset() {
        share.invalidate()
        request = nil
        task?.cancel()
        task = nil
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
        let revision = preview.controlID
        return YearInReviewPreviewControls(
            state: self.cardID == cardID ? preview.state : .idle,
            generate: { [weak self] in
                guard let self, self.preview.controlID == revision else { return }
                self.requestPreview(cardID: cardID)
            },
            discard: { [weak self] in
                guard let self, self.preview.controlID == revision else { return }
                self.discardPreview(cardID: cardID)
            },
            sharing: YearInReviewShareTicket(model: self, cardID: cardID).map { ($0, preview.share) }
        )
    }

    func configurePreview(_ renderer: YearInReviewPreviewRenderer, version: YearInReviewPreviewVersion = .current) {
        objectWillChange.send()
        preview.reset()
        preview.renderer = renderer
        preview.version = version
    }

    func discardPreview(cardID: UUID) {
        guard contentForPreview(cardID) != nil else { return }
        objectWillChange.send()
        preview.reset()
    }

    func requestPreview(cardID: UUID) {
        guard let content = contentForPreview(cardID) else { return }
        switch preview.state {
        case .idle, .failed: break
        case .rendering, .ready: return
        }
        let request = UUID()
        let version = preview.version
        let renderer = preview.renderer
        objectWillChange.send()
        preview.request = request
        preview.state = .rendering
        preview.task = Task { @MainActor [weak self] in
            let outcome: YearInReviewPreviewState
            do {
                outcome = .ready(try await renderer.preview(content, version: version))
            } catch {
                outcome = .failed(error as? YearInReviewPreviewError ?? .unavailable)
            }
            guard let self, !Task.isCancelled, self.preview.request == request,
                  self.preview.version == version, self.contentForPreview(cardID) == content else { return }
            self.objectWillChange.send()
            self.preview.task = nil
            self.preview.state = outcome
        }
    }
}
