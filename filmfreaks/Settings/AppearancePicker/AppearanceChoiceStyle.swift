internal import SwiftUI

extension View {
    func appearanceChoiceStyle() -> some View {
        modifier(AppearanceChoiceStyle())
    }
}

private struct AppearanceChoiceStyle: ViewModifier {
    @Environment(\.dynamicTypeSize) private var size

    func body(content: Content) -> some View {
        Group {
            if size > .xLarge {
                content.pickerStyle(.menu)
            } else {
                content.pickerStyle(.segmented)
            }
        }
        .frame(minHeight: 44)
    }
}
