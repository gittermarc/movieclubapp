internal import SwiftUI

private struct AppMoviesLayoutTestStatus: ViewModifier {
    let showsColumns: Bool

    func body(content: Content) -> some View {
        #if DEBUG
        content.overlay(alignment: .bottomLeading) {
            if AppShellUITestConfiguration.isEnabled {
                Text(showsColumns ? "twoColumns" : "compact")
                    .font(.system(size: 5))
                    .accessibilityIdentifier("shell.movies.layout")
                    .allowsHitTesting(false)
            }
        }
        #else
        content
        #endif
    }
}

extension View {
    func appMoviesLayoutTestStatus(showsColumns: Bool) -> some View {
        modifier(AppMoviesLayoutTestStatus(showsColumns: showsColumns))
    }
}
