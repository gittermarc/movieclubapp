import CoreGraphics
internal import SwiftUI

/// The panel label travels with its number when the two columns stack.
struct YearInReviewSplitScreen: View {
    let left: String
    let leftLabel: String
    let right: String
    let rightLabel: String
    let size: YearInReviewStorySize
    @MovieDetailAccessibility private var accessibility

    private var stack: Bool {
        size.stacksControls || left.count > 6 || right.count > 6
    }

    var body: some View {
        let layout = stack
            ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 11))
        layout {
            panel(left, label: leftLabel)
            // The captions need not have the same height when stacked.
            Rectangle()
                .fill(YearInReviewStoryStyle.cream.opacity(accessibility.increasedContrast ? 1 : 0.53))
                .frame(width: stack ? nil : 1, height: stack ? 1 : 54)
                .padding(stack ? .horizontal : .vertical, 8)
                .accessibilityHidden(true)
            panel(right, label: rightLabel)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func panel(_ value: String, label: String) -> some View {
        let longest = max(left.count, right.count)
        let column = stack ? size.artWidth : max(1, (size.artWidth - 23) / 2)
        let scale: CGFloat = size.textSize.isAccessibilitySize ? 1.12 : 1.55
        let points = max(1, min(58, column * scale / CGFloat(max(3, longest))))
        return VStack(spacing: 3) {
            Text(verbatim: value)
                .font(.custom("BebasNeue-Regular", size: points, relativeTo: .largeTitle))
                .monospacedDigit()
                .foregroundStyle(YearInReviewStoryStyle.mint)
            Text(verbatim: label)
                .font(YearInReviewStoryStyle.copy)
        }
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
    }
}
