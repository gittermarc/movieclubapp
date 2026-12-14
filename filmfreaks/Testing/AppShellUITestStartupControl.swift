#if DEBUG
import Combine
internal import SwiftUI

/// Most scenarios manually release the animation. Performance runs await SwiftUI.
@MainActor
final class AppShellUITestStartupControl: ObservableObject {
    let presentation: AppStartupPresentation
    private let boundary: AppShellUITestStartupBoundary

    init(performance: PerformanceRun? = nil) {
        let boundary = AppShellUITestStartupBoundary(
            holdsCompletion: AppShellUITestConfiguration.holdsStartupCompletion
        )
        self.boundary = boundary
        if let performance {
            let native = AppStartupPresentation.live()
            native.didReleaseForMeasurement = { [weak performance] in performance?.released() }
            presentation = native
            return
        }
        presentation = AppStartupPresentation(animate: { changes, completion in
            changes()
            boundary.receive(completion)
        })
    }

    func release() { boundary.release() }
}

@MainActor
private final class AppShellUITestStartupBoundary {
    let holdsCompletion: Bool
    private var completion: AppStartupPresentation.Completion?

    init(holdsCompletion: Bool) { self.holdsCompletion = holdsCompletion }

    func receive(_ completion: @escaping AppStartupPresentation.Completion) {
        if holdsCompletion {
            self.completion = completion
        } else {
            completion()
        }
    }

    func release() {
        let action = completion
        completion = nil
        action?()
    }
}

@MainActor
struct AppShellUITestStartupControls: View {
    @ObservedObject var presentation: AppStartupPresentation
    @ObservedObject private var quickstart = AppQuickStartCoordinator.shared
    let fixtureIsReady: Bool
    let release: () -> Void

    var body: some View {
        HStack(spacing: 3) {
            Text(phaseDescription).accessibilityIdentifier("shell.fixture.startup.phase")
            Text(fixtureIsReady && presentation.isReleased ? "true" : "false")
                .accessibilityIdentifier("shell.fixture.startup.ready")
            Text(quickstart.owner == nil ? "none" : "owned")
                .accessibilityIdentifier("shell.fixture.startup.quickstartOwner")
            Button("Start freigeben", action: release)
                .buttonStyle(.bordered)
                .accessibilityIdentifier("shell.fixture.startup.release")
        }
        .font(.caption2)
    }

    private var phaseDescription: String {
        switch presentation.phase {
        case .visible: "visible"
        case .fading: "fading"
        case .released: "released"
        }
    }
}
#endif
