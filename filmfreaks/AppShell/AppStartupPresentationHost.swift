internal import SwiftUI

extension AppStartupPresentation {
    /// Completion is supplied by SwiftUI after the opacity animation has been
    /// removed, not by a deadline or by reaching the model's target value.
    static func live() -> AppStartupPresentation {
        AppStartupPresentation(animate: { changes, completion in
            withAnimation(.easeOut(duration: 0.2), completionCriteria: .removed) {
                changes()
            } completion: {
                completion()
            }
        }, withoutAnimation: { changes in
            var transaction = Transaction(animation: nil)
            transaction.disablesAnimations = true
            withTransaction(transaction) { changes() }
        })
    }
}

/// Keeps the same content mounted through every presentation phase. Window IDs
/// belong to this host; the supplied presentation owner belongs to the process.
@MainActor
struct AppStartupPresentationHost<Content: View>: View {
    @ObservedObject var presentation: AppStartupPresentation
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var windowID = UUID()
    /// Local injection for isolated hosts; never writes system preferences.
    var reduceMotionOverride: Bool? = nil
    let content: (Bool, @escaping AppStartupPresentation.Completion) -> Content

    private var reduceMotion: Bool { reduceMotionOverride ?? systemReduceMotion }

    var body: some View {
        ZStack {
            content(presentation.isReleased, {
                presentation.shellDidMount(windowID: windowID, reduceMotion: reduceMotion)
            })
            .allowsHitTesting(presentation.isReleased)
            .accessibilityHidden(!presentation.isReleased)

            if !presentation.isReleased {
                SplashView()
                    .opacity(presentation.opacity)
                    // Removal itself must never keep a covering transition alive
                    // after isReleased has admitted Quickstart or a push.
                    .transition(.identity)
                    .zIndex(3)
            }
        }
        .onChange(of: reduceMotion) { _, value in
            presentation.reduceMotionChanged(value, windowID: windowID)
        }
        .onDisappear { presentation.windowDidDisappear(windowID: windowID) }
    }
}
