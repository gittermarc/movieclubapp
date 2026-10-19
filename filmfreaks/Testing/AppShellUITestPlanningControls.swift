#if DEBUG
internal import SwiftUI

struct AppShellUITestPlanningControls: View {
    @ObservedObject var fixture: AppShellUITestFixture

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack {
                Button("Schrift") { fixture.planningUsesLargeText.toggle() }
                    .accessibilityIdentifier("shell.fixture.planning.text")
                    .accessibilityValue(fixture.planningUsesLargeText ? "large" : "normal")
                Button("Bewegung") { fixture.planningReducesMotion.toggle() }
                    .accessibilityIdentifier("shell.fixture.planning.motion")
                    .accessibilityValue(fixture.planningReducesMotion ? "reduced" : "normal")
                Button("Transparenz") { fixture.planningReducesTransparency.toggle() }
                    .accessibilityIdentifier("shell.fixture.planning.transparency")
                Button("Kontrast") { fixture.planningIncreasesContrast.toggle() }
                    .accessibilityIdentifier("shell.fixture.planning.contrast")
                Button("320 Punkte") { fixture.forcedWidth = 320 }
                    .accessibilityIdentifier("shell.fixture.planning.narrow")
                Button("Fensterbreite") { fixture.forcedWidth = nil }
                    .accessibilityIdentifier("shell.fixture.planning.wide")
            }
            .buttonStyle(.bordered)
        }
        .font(.system(size: 9))
        .accessibilityIdentifier("shell.fixture.planning.controls")
    }
}
#endif
