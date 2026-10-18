internal import SwiftUI

/// A blocked launch needs no stores or preferences to explain its safe reason.
/// The same fixed reason is included in live-service errors after app launch.
struct DataSafetyIsolationStatusView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Label("Live-Dienste deaktiviert", systemImage: "lock.shield")
                    .font(.headline)
                Text("Dieser Prozess wurde als Test oder Preview erkannt. Die App verwendet isolierte Daten und startet keine Live-Dienste.")
                    .fixedSize(horizontal: false, vertical: true)
                Text(DataSafetyRuntime.currentSnapshot.effectiveDecision.diagnosticDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("runtime.isolation.reason")
            }
            .frame(maxWidth: 600, alignment: .leading)
            .padding()
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .accessibilityIdentifier("isolated-test-host")
    }
}
