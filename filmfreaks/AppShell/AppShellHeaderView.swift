internal import SwiftUI

/// One window-level header, independent of the active tab's navigation bars.
struct AppShellHeaderView<Context: View>: View {
    private let context: Context

    init(@ViewBuilder context: () -> Context) {
        self.context = context()
    }

    var body: some View {
        context
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("shell.header")
    }
}
