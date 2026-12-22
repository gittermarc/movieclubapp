internal import SwiftUI

struct MovieNightPollTimeText: View {
    @MovieNightTheme private var theme
    let time: MovieNightPollTimeLabel

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(time.primary)
            if let secondary = time.secondary {
                Text(secondary).font(.callout).foregroundStyle(theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(time.accessibilityLabel)
    }
}
