internal import SwiftUI

/// One window-level header, independent of the active tab's navigation bars.
/// The context wraps within the space left by the always reachable settings button.
struct AppShellHeaderView<Context: View>: View {
    let onSettings: () -> Void
    private let context: Context

    init(onSettings: @escaping () -> Void, @ViewBuilder context: () -> Context) {
        self.onSettings = onSettings
        self.context = context()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            context
                .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            Button(action: onSettings) {
                Label("Einstellungen", systemImage: "gearshape")
                    .labelStyle(.iconOnly)
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Einstellungen")
            .accessibilityHint("Öffnet die App-Einstellungen")
            .accessibilityIdentifier("shell.global.settings")
            .layoutPriority(1)
            .padding(.top, 4)
            .padding(.trailing, 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("shell.header")
    }
}
