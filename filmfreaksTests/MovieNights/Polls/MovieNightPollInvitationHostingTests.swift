#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI
import Testing
import UIKit
@testable import filmfreaks

@MainActor
@Suite(.serialized)
struct MovieNightPollInvitationHostingTests {
    @Test func invitationAndReviewGrowAtAX5AndFitNarrowAndResizableWidths() async throws {
        try await withPlanningFixture { f in
            let display = try isolatedDisplay()
            let model = MovieNightPollCreateModel(authority: f.planningAuthority(), nights: f.nights,
                makeAuthority: { f.planningAuthority() }, now: { PollTestSupport.now })
            model.tap(.init(year: 2099, month: 1, day: 9))
            model.tap(.init(year: 2099, month: 1, day: 16))
            model.beginReview()
            model.setInvitationEditing(true)
            let accepted = model.applyInvitation(.init(title: "Unser erster gemeinsamer Filmabend im neuen Jahr",
                note: "Bringt eure Lieblingsfilme mit.\nFür Popcorn ist gesorgt."))
            model.setInvitationEditing(false)
            try #require(accepted)
            let draft = model.draft
            let zone = try #require(TimeZone(identifier: "America/New_York"))
            for preset in DisplaySettings.AppearancePreset.allCases {
                display.applyPreset(preset)
                let widths: [CGFloat] = preset == .redCarpet || preset == .driveIn ? [288, 508, 720] : [288]
                for width in widths {
                    var normalHeight: CGFloat = 0
                    for large in [false, true] {
                        let access = MovieDetailAccessibilitySettings(reduceMotion: true,
                            reduceTransparency: large, increasedContrast: large)
                        let page = MovieNightPollReviewView(model: model, contextIsCurrent: true)
                            .fixedSize(horizontal: false, vertical: true)
                            .movieNightPage(display).environmentObject(display)
                            .environment(\.timeZone, zone)
                            .environment(\.locale, Locale(identifier: "de_DE"))
                            .environment(\.movieDetailAccessibilityOverride, access)
                            .environment(\.horizontalSizeClass, width >= 500 ? .regular : .compact)
                            .dynamicTypeSize(large ? .accessibility5 : .large)
                            .fontDesign(display.preferredFontDesign)
                        let host = UIHostingController(rootView: page)
                        let size = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
                        #expect(size.width.isFinite && size.width > 0 && size.width <= width + 1)
                        #expect(size.height.isFinite && size.height >= 2 * 44 && size.height < 100_000)
                        if large { #expect(size.height > normalHeight) }
                        else { normalHeight = size.height }
                    }
                }
            }
            #expect(model.draft == draft && model.isReviewing && model.submission == nil)
            #expect(display.defaults == nil)
        }
    }

    @Test func themeChangeKeepsFocusedNativeEditorAndUnappliedText() async throws {
        let display = try isolatedDisplay()
        display.applyPreset(.redCarpet)
        let editor = MovieNightPollInvitationEditor(input: .init(title: "Kinotest"),
            suggestion: "Filmabend im Januar", showNote: false, canEdit: true,
            onCancel: { Issue.record("Kein automatischer Abbruch.") },
            onApply: { _ in Issue.record("Kein automatisches Übernehmen."); return false })
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let preferred = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        let scene = try #require(preferred)
        let previous = scene.windows.first { $0.isKeyWindow }
        let window = UIWindow(windowScene: scene)
        let host = InvitationFocusHost(rootView: AnyView(editor.environmentObject(display)))
        window.rootViewController = host
        defer {
            window.endEditing(true)
            window.isHidden = true
            window.rootViewController = nil
            previous?.makeKey()
        }
        window.makeKeyAndVisible()
        try await dataSafetyEventually("Das native Titelfeld muss bereit sein.") {
            window.layoutIfNeeded()
            return host.hasAppeared && host.viewIfLoaded?.window === window && self.titleField(in: window) != nil
        }
        let field = try #require(titleField(in: window))
        let keyboard = try #require(field as? UIKeyInput)
        let focused = field.becomeFirstResponder()
        try #require(focused)
        keyboard.insertText("7")
        try await dataSafetyEventually("Die lokale Eingabe muss im Feld stehen.") {
            self.text(in: field).contains("7")
        }
        let staged = text(in: field)
        display.applyPreset(.driveIn)
        await Task.yield()
        window.layoutIfNeeded()
        #expect(field.isFirstResponder && field.window === window)
        #expect(text(in: field) == staged)
        #expect(display.defaults == nil)
    }

    private func isolatedDisplay() throws -> DisplaySettings {
        let runtime = DataSafetyRuntime.currentSnapshot
        try #require(runtime.launchDecision.mode == .testing)
        try #require(runtime.requiresIsolation && !runtime.allowsLiveServices)
        return DisplaySettings.transient()
    }

    private func titleField(in view: UIView) -> UIView? {
        if view is UIKeyInput, text(in: view) == "Kinotest" { return view }
        for child in view.subviews {
            if let field = titleField(in: child) { return field }
        }
        return nil
    }

    private func text(in view: UIView) -> String {
        if let field = view as? UITextField { return field.text ?? "" }
        if let field = view as? UITextView { return field.text ?? "" }
        return ""
    }
}

/// The field can be available while UIKit is still presenting the test window.
@MainActor
private final class InvitationFocusHost: UIHostingController<AnyView> {
    private(set) var hasAppeared = false

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        hasAppeared = true
    }
}
#endif
