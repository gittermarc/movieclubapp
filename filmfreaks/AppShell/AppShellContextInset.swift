internal import SwiftUI

/// Applied to navigation content, never to TabView or NavigationStack itself.
/// Keeping the same modifier when its bar is absent preserves feature identity.
struct AppShellContextInset<Bar: View>: ViewModifier {
    @Environment(\.appShellContextAction) private var action
    var reader = AppearancePaletteReader()
    let isEnabled: Bool
    var stylesNavigationBar = true
    let bar: (AppShellHeaderView<ClubContextHeaderView>) -> Bar

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .top, spacing: 0) {
                if isEnabled, let action {
                    let header = AppShellHeaderView {
                        ClubContextHeaderView(onAction: action.perform)
                    }
                    bar(header)
                        .padding(.bottom, 2)
                        .background(contextBackground)
                }
            }
            // The wide, permanently mounted collection column also has its
            // own navigation bar when the detail column owns the sole inset.
            .background {
                if stylesNavigationBar { AppShellBarBackground(bar: .navigation) }
            }
    }

    private var contextBackground: AnyShapeStyle {
        guard let surface = reader.current?.shellSurface else { return AnyShapeStyle(.bar) }
        return AnyShapeStyle(surface.header)
    }
}

/// Keep the action outside the header's accessibility frame. The same
/// context stays in the first slot as the action appears and disappears.
struct AppShellContextRow<Header: View, Accessory: View>: View {
    let header: Header
    let accessory: Accessory

    var body: some View {
        HStack(spacing: 0) {
            header
            accessory
        }
    }
}

extension View {
    func appShellContextInset(isEnabled: Bool = true, stylesNavigationBar: Bool = true) -> some View {
        modifier(AppShellContextInset(isEnabled: isEnabled, stylesNavigationBar: stylesNavigationBar) { $0 })
    }

    func appShellContextInset<Accessory: View>(@ViewBuilder accessory: () -> Accessory) -> some View {
        let item = accessory()
        return modifier(AppShellContextInset(isEnabled: true) { header in
            AppShellContextRow(header: header, accessory: item)
        })
    }
}
