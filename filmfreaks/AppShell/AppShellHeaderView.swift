internal import SwiftUI

/// One visible context bar in the owning navigation content or movie column.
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
