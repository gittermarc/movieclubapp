internal import SwiftUI

/// Constrains the existing content inside its scroll surface. Resizing never
/// exchanges feature roots, models, navigation stacks or scroll identities.
private struct AppSectionReadableWidth: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let maximum: CGFloat

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: dynamicTypeSize.isAccessibilitySize ? min(maximum, 760) : maximum,
                   alignment: .topLeading)
            .frame(maxWidth: .infinity, alignment: .top)
    }
}

extension View {
    func appSectionReadableWidth(maximum: CGFloat = 1_040) -> some View {
        modifier(AppSectionReadableWidth(maximum: maximum))
    }
}
