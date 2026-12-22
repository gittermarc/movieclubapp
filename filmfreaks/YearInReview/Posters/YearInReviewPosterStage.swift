import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewPosterStage<Content: View>: View {
    let reel: YearInReviewReel
    let posterWidth: CGFloat
    @ViewBuilder let content: (YearInReviewPosterDisplay) -> Content
    @Environment(\.yearInReviewPosterModel) private var model
    @Environment(\.displayScale) private var scale
    #if DEBUG && targetEnvironment(simulator)
    @Environment(\.yearInReviewPosterProbe) private var probe
    #endif

    var body: some View {
        if let model, let spec = YearInReviewImageSpec(
            kind: .poster, pointSize: CGSize(width: posterWidth, height: posterWidth * 1.5),
            displayScale: scale
        ) {
            YearInReviewConnectedPosters(model: model, reel: reel, spec: spec, content: content)
        } else {
            content(standalone)
        }
    }

    private var standalone: YearInReviewPosterDisplay {
        #if DEBUG && targetEnvironment(simulator)
        var display = YearInReviewPosterDisplay()
        if let probe, reel.permitsExplicitLoad {
            display.animateFan = reel.animateFan
            if let credits = reel.credits {
                display.hasPortraits = true
                display.personIDs = credits.people.map(\.id)
            }
            switch probe {
            case .available: display.load = {}
            case .loading: display.loading = true
            case .failed:
                display.failed = true
                display.load = {}
            }
        }
        return display
        #else
        return YearInReviewPosterDisplay()
        #endif
    }
}

private nonisolated struct YearInReviewPosterKey: Equatable {
    let token: UUID
    let spec: YearInReviewImageSpec
}

private struct YearInReviewConnectedPosters<Content: View>: View {
    @ObservedObject var model: YearInReviewModel
    let reel: YearInReviewReel
    let spec: YearInReviewImageSpec
    let content: (YearInReviewPosterDisplay) -> Content
    @State private var mount: YearInReviewPosterMount?
    @State private var animated: UUID?

    var body: some View {
        let binding = model.posterBinding
        let animate = animated == reel.token || binding.shouldAnimate(reel)
        let display = binding.display(for: reel, mount: mount, spec: spec, animate: animate)
        content(display)
            .task(id: YearInReviewPosterKey(token: reel.token, spec: spec)) { @MainActor in
                guard !Task.isCancelled else { return }
                if binding.shouldAnimate(reel) { animated = reel.token }
                mount = binding.bind(reel: reel, spec: spec)
            }
            .onDisappear {
                if let mount { binding.unbind(mount) }
                mount = nil
                animated = nil
            }
    }
}
