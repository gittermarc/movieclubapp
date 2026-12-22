internal import SwiftUI

/// A presentation-only disclosure: expanding never changes a Movie or draft.
struct MovieDetailDisclosureSection<Content: View>: View {
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility
    @State private var isExpanded = false
    let title: String
    let systemImage: String
    let accessibilityIdentifier: String
    private let content: Content

    init(title: String, systemImage: String, accessibilityIdentifier: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.accessibilityIdentifier = accessibilityIdentifier
        self.content = content()
    }

    var body: some View {
        MovieDetailSectionCard {
            DisclosureGroup(isExpanded: $isExpanded) {
                content
                    .padding(.top, 8)
            } label: {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .tint(theme.palette?.accent ?? .primary)
            .accessibilityIdentifier(accessibilityIdentifier)
            .transaction { transaction in
                if accessibility.reduceMotion { transaction.animation = nil }
            }
        }
    }
}
