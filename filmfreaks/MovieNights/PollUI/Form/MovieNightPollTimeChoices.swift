import Foundation
internal import SwiftUI

struct MovieNightPollTimeChoices: View {
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.dynamicTypeSize) private var size
    let time: MovieNightPollStartTime
    let choose: (MovieNightPollStartTime) -> Void
    let other: (() -> Void)?

    private var shared: Bool { other != nil }
    private var custom: Bool { !MovieNightPollStartTime.common.contains(time) }

    var body: some View {
        if size.isAccessibilitySize {
            VStack(spacing: 8) { choices }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { choices }
                Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                    GridRow { choice(0); choice(1) }
                    GridRow { choice(2); fourth }
                }
                VStack(spacing: 8) { choices }
            }
        }
    }

    @ViewBuilder private var choices: some View {
        ForEach(0..<3, id: \.self) { choice($0) }
        fourth
    }

    @ViewBuilder private var fourth: some View {
        if let other {
            button("Andere", key: "other", selected: custom, action: other)
                .accessibilityLabel(custom ? "Andere Uhrzeit, \(time.text) Uhr" : "Andere Uhrzeit")
        } else {
            choice(3)
        }
    }

    private func choice(_ index: Int) -> some View {
        let value = MovieNightPollStartTime.presets[index]
        return button(value.text, key: value.key, selected: value == time) { choose(value) }
            .accessibilityLabel("\(value.text) Uhr")
    }

    private func button(_ text: String, key: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 3) {
                if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                Text(text)
            }
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
        }
        .movieNightChoiceButton(selected, standardTint: display.tintColor)
        .accessibilityIdentifier("movieNight.poll." + (shared ? "shared." : "time.preset.") + key)
    }
}
