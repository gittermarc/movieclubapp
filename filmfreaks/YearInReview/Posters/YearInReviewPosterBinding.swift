import Foundation

nonisolated struct YearInReviewPosterMount: Equatable, Sendable {
    let identity = UUID()
    let ticket: UUID
    let token: UUID
    let context: YearInReviewImageContext
    let spec: YearInReviewImageSpec
    let portraits: [YearInReviewImageRequest]
}

/// Only the visible stage can present images or use a tap. A view can be
/// remounted with exactly the same ticket while its predecessor disappears.
@MainActor
final class YearInReviewPosterBinding {
    private weak var model: YearInReviewModel?
    private let session: YearInReviewImageSession
    private var active: YearInReviewPosterMount?
    private var permission = UUID()
    private var animated: UUID?

    #if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
    // Observe the actual validated display handoff to the mounted SwiftUI
    // stage, including the first partial result, without publishing state.
    var visualPresentation: (@MainActor (YearInReviewPosterMount, YearInReviewPosterDisplay) -> Void)?
    #endif

    init(model: YearInReviewModel, session: YearInReviewImageSession) {
        self.model = model
        self.session = session
    }

    private func visible(_ reel: YearInReviewReel) -> Bool {
        guard let model, !reel.films.isEmpty, model.story.reelID == reel.token else { return false }
        switch reel.location {
        case .entry: return model.entryReel == reel
        case .opening, .calendar, .quiz, .genres, .award, .memory, .credits, .personalAward:
            return model.storyPage?.reel == reel
        case .twin, .hidden: return false
        }
    }

    func shouldAnimate(_ reel: YearInReviewReel) -> Bool {
        reel.animateFan && reel.token != animated && visible(reel)
    }

    func bind(reel: YearInReviewReel, spec: YearInReviewImageSpec) -> YearInReviewPosterMount? {
        guard !Task.isCancelled, spec.kind == .poster, visible(reel),
              let model, let access = model.imageAccess else { return nil }
        if reel.animateFan { animated = reel.token }
        // The v1 measurement and uninjected previews have no image source.
        // Do not even capture a catalog for those hosts.
        guard session.supportsLocalPosters else { return nil }
        let portraits = reel.credits?.portraitRequests(for: spec) ?? []
        let requests = portraits + reel.films.map { YearInReviewImageRequest(filmID: $0.id, spec: spec) }
        let scene = YearInReviewImageScene(requests, month: reel.month, distinguishPosters: reel.distinguishPosters)
        let plan = YearInReviewImagePlan(current: scene)
        guard let ticket = model.prepareImages(plan, access: access) else { return nil }
        let next = YearInReviewPosterMount(ticket: ticket, token: reel.token, context: access.context,
                                           spec: spec, portraits: portraits)
        active = next
        permission = UUID()
        return next
    }

    func unbind(_ mount: YearInReviewPosterMount) {
        guard active == mount else { return }
        active = nil
        model?.cancelImages(ticket: mount.ticket)
    }

    private func accepts(_ mount: YearInReviewPosterMount, reel: YearInReviewReel) -> Bool {
        active == mount && mount.token == reel.token && session.ticket == mount.ticket
            && visible(reel) && model?.imageAccess?.context == mount.context
    }

    func display(for reel: YearInReviewReel, mount: YearInReviewPosterMount?,
                 spec: YearInReviewImageSpec?, animate: Bool) -> YearInReviewPosterDisplay {
        var result = YearInReviewPosterDisplay(animateFan: animate)
        guard let mount, mount.spec == spec, accepts(mount, reel: reel), let model else { return result }
        result.hasPortraits = !mount.portraits.isEmpty
        for request in mount.portraits {
            if let id = request.personID,
               case .ready(let bitmap) = model.imageState(for: request, ticket: mount.ticket) {
                result.portraits[id] = bitmap
            }
        }
        for film in reel.films {
            let request = YearInReviewImageRequest(filmID: film.id, spec: mount.spec)
            if case .ready(let bitmap) = model.imageState(for: request, ticket: mount.ticket) {
                result.bitmaps[film.id] = bitmap
            }
        }
        guard accepts(mount, reel: reel) else { return YearInReviewPosterDisplay() }
        if reel.distinguishPosters && session.needsDistinctTitleCards(ticket: mount.ticket) {
            result.bitmaps.removeAll()
        }
        guard reel.permitsExplicitLoad else { return result }
        result.loading = session.isLoadingMissingPosters
        result.failed = session.missingPosterLoadFailed
        if session.canLoadMissingPosters(ticket: mount.ticket) {
            let stamp = permission
            let ids = session.missingPersonIDs(ticket: mount.ticket)
            result.personIDs = ids
            result.load = { [weak self] in
                guard let self, self.permission == stamp, self.accepts(mount, reel: reel),
                      reel.permitsExplicitLoad, self.session.missingPersonIDs(ticket: mount.ticket) == ids,
                      self.session.canLoadMissingPosters(ticket: mount.ticket) else { return }
                self.permission = UUID()
                self.session.loadMissingPosters(ticket: mount.ticket)
            }
        }
        #if DEBUG && targetEnvironment(simulator) && TMC_FILMJAHR_VISUAL
        visualPresentation?(mount, result)
        #endif
        return result
    }
}
