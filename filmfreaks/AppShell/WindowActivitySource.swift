import CoreGraphics
import Foundation
internal import SwiftUI
internal import UIKit

@MainActor
protocol WindowActivitySourceAnchor: AnyObject {
    func detach()
}

/// Transparent, non-interactive background with the actual invoking button's size.
@MainActor
final class WindowActivitySource: UIView {
    weak var anchor: (any WindowActivitySourceAnchor)?

    override func willMove(toWindow newWindow: UIWindow?) {
        if let window, window !== newWindow { anchor?.detach() }
        super.willMove(toWindow: newWindow)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        let name = UIScene.didDisconnectNotification
        NotificationCenter.default.removeObserver(self, name: name, object: nil)
        if let scene = window?.windowScene {
            NotificationCenter.default.addObserver(self, selector: #selector(disconnected(_:)), name: name, object: scene)
        }
    }

    @objc private func disconnected(_ notification: Notification) {
        anchor?.detach()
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
final class WindowActivitySourceRef {
    weak var view: WindowActivitySource?
}

struct WindowActivityBackground: UIViewRepresentable {
    let source: WindowActivitySourceRef

    func makeUIView(context: Context) -> WindowActivitySource {
        let view = WindowActivitySource(frame: .zero)
        view.isUserInteractionEnabled = false
        view.isAccessibilityElement = false
        source.view = view
        return view
    }

    func updateUIView(_ uiView: WindowActivitySource, context: Context) {
        source.view = uiView
    }

    static func dismantleUIView(_ uiView: WindowActivitySource, coordinator: ()) {
        uiView.anchor?.detach()
    }
}
