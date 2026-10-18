internal import SwiftUI

/// Applied to navigation content, never to TabView or NavigationStack itself.
/// Keeping the same modifier when its bar is absent preserves feature identity.
struct AppShellContextInset: ViewModifier {
    @Environment(\.appShellContextAction) private var action
    var isEnabled = true

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .top, spacing: 0) {
                if isEnabled, let action {
                    AppShellHeaderView {
                        ClubContextHeaderView(onAction: action.perform)
                    }
                    .padding(.bottom, 2)
                    .background(.bar)
                }
            }
    }
}

extension View {
    func appShellContextInset(isEnabled: Bool = true) -> some View {
        modifier(AppShellContextInset(isEnabled: isEnabled))
    }
}
