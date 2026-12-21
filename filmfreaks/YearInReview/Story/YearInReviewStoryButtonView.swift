internal import SwiftUI

struct YearInReviewStoryIconView: View {
    let symbol: String
    let label: String
    let id: String
    var outlined = false
    let perform: () -> Void
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Button(action: perform) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 46, height: 46)
                .overlay {
                    if outlined || accessibility.increasedContrast {
                        Circle().strokeBorder(YearInReviewStoryStyle.cream,
                                              lineWidth: accessibility.increasedContrast ? 2 : 1)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier("yearInReview.story.\(id)")
    }
}

struct YearInReviewStoryButtonView: View {
    let label: String
    let symbol: String
    let id: String
    let accent: Color
    var primary = false
    let perform: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Button(action: perform) {
            HStack(spacing: 8) {
                Text(verbatim: label)
                    .font(YearInReviewStoryStyle.label)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                if !textSize.isAccessibilitySize {
                    Image(systemName: symbol)
                        .font(.subheadline.weight(.semibold))
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: primary ? 50 : 44)
            .foregroundStyle(primary ? YearInReviewStoryStyle.midnight : YearInReviewStoryStyle.cream)
            .background(primary ? accent : Color.clear, in: border)
            .overlay {
                if accessibility.increasedContrast {
                    border.strokeBorder(YearInReviewStoryStyle.cream, lineWidth: 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityIdentifier("yearInReview.story.\(id)")
    }

    private var border: RoundedRectangle { RoundedRectangle(cornerRadius: 25, style: .continuous) }
}
