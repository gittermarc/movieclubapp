#if DEBUG && targetEnvironment(simulator)
import Foundation
import UIKit
import Testing
@testable import filmfreaks

@MainActor
struct RecommendationLayoutScrollTests {
    private let page = CGRect(x: 0, y: 0, width: 280, height: 5_200)

    private func makePage() throws -> UIScrollView {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        let view = UIScrollView(frame: page)
        view.contentInsetAdjustmentBehavior = .never
        view.contentSize = CGSize(width: page.width, height: 7_500)
        return view
    }

    @Test func libraryNeedsNewFramesAfterScrollingAndKeepsThePosterOffset() throws {
        let outer = try makePage()
        let posters = UIScrollView(frame: CGRect(x: 0, y: 6_602, width: 280, height: 850))
        posters.contentSize = CGSize(width: 940, height: 850)
        posters.contentOffset = CGPoint(x: 80, y: 0)
        outer.addSubview(posters)
        let card = CGRect(x: 42, y: 6_602, width: 148, height: 204)
        let button = CGRect(x: 42, y: 7_241.99, width: 148, height: 167.5)
        let policy = RecommendationLayoutScroll.lastSection
        let first = policy.isReady(in: outer, viewport: page, measured: [card, button], expected: 2)
        #expect(!first)
        #expect(outer.contentOffset.y == 2_300)
        #expect(posters.contentOffset == CGPoint(x: 80, y: 0))
        let stale = policy.isReady(in: outer, viewport: page, measured: [card, button], expected: 2)
        #expect(!stale)
        let visible = [card, button].map { $0.offsetBy(dx: 0, dy: -outer.contentOffset.y) }
        let ready = policy.isReady(in: outer, viewport: page, measured: visible, expected: 2)
        #expect(ready)
    }

    @Test func searchMustReachItsTargetWithoutTestAssistance() throws {
        let view = try makePage()
        let button = CGRect(x: 42, y: 6_116.99, width: 148, height: 167.5)
        let policy = RecommendationLayoutScroll.automaticTarget
        let pending = policy.isReady(in: view, viewport: page, measured: [button], expected: 1)
        #expect(!pending)
        #expect(view.contentOffset == .zero)
        let arrived = policy.isReady(in: view, viewport: page,
                                     measured: [button.offsetBy(dx: 0, dy: -1_200)], expected: 1)
        #expect(arrived)
    }

    @Test func retryNeedsTheWholeControlAndCannotPassOnAMissingRow() throws {
        let list = try makePage()
        list.contentSize = CGSize(width: page.width, height: 5_206)
        list.contentInset = UIEdgeInsets(top: 0, left: 0, bottom: 10, right: 0)
        let policy = RecommendationLayoutScroll.lastSection
        let button = CGRect(x: 32, y: 4_942.5, width: 216, height: 263.5)
        let clipped = policy.isReady(in: list, viewport: page, measured: [button], expected: 1)
        #expect(!clipped)
        #expect(list.contentOffset.y == 16)
        let missing = policy.isReady(in: list, viewport: page, measured: [], expected: 1)
        #expect(!missing)
        let visible = button.offsetBy(dx: 0, dy: -16)
        let ready = policy.isReady(in: list, viewport: page, measured: [visible], expected: 1)
        #expect(ready)
        #expect(list.contentOffset.y == 16)
    }
}
#endif
