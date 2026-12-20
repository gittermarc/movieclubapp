import CoreGraphics
internal import SwiftUI
internal import UIKit

/// A transparent background with exactly the invoking button's size.
@MainActor
final class YearInReviewShareSource: UIView {
    weak var anchor: YearInReviewShareAnchor?

    override func willMove(toWindow newWindow: UIWindow?) {
        if let window, window !== newWindow { anchor?.detach() }
        super.willMove(toWindow: newWindow)
    }

    var owningController: UIViewController? {
        var responder: UIResponder? = next
        while let current = responder {
            if let controller = current as? UIViewController { return controller }
            responder = current.next
        }
        return nil
    }

    func isVisible(in window: UIView) -> Bool {
        let rect = convert(bounds, to: window)
        guard !rect.isEmpty, !rect.isInfinite else { return false }
        var visible = window.bounds.intersection(rect)
        var node: UIView? = self
        while let current = node {
            guard !current.isHidden, current.alpha > 0.01 else { return false }
            if current.clipsToBounds {
                visible = visible.intersection(current.convert(current.bounds, to: window))
            }
            node = current.superview
        }
        return !visible.isEmpty && visible.contains(CGPoint(x: rect.midX, y: rect.midY))
    }
}

@MainActor
final class YearInReviewShareSourceRef {
    weak var view: YearInReviewShareSource?
}

struct YearInReviewShareBackground: UIViewRepresentable {
    let source: YearInReviewShareSourceRef

    func makeUIView(context: Context) -> YearInReviewShareSource {
        let view = YearInReviewShareSource(frame: .zero)
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        source.view = view
        return view
    }

    func updateUIView(_ uiView: YearInReviewShareSource, context: Context) {
        source.view = uiView
    }

    static func dismantleUIView(_ uiView: YearInReviewShareSource, coordinator: ()) {
        uiView.anchor?.detach()
    }
}
