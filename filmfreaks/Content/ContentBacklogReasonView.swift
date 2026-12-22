internal import SwiftUI

/// Only expansion is local. The visible explanation always comes from the
/// current item, even if the same film remains on screen after a refresh.
struct ContentBacklogReasonView: View {
    let movieID: UUID
    let title: String
    let reason: String
    let compact: Bool

    @State private var expanded = false
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility
    @ContentLibraryTheme private var theme

    private var accent: Color {
        theme.palette?.accent ?? (accessibility.increasedContrast ? Color.primary : display.tintColor)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: display.metrics.cardVerticalSpacing) {
            if compact { disclosure }
            if !compact || expanded {
                Text(verbatim: reason)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, display.metrics.rowPadding)
                    .background(alignment: .leading) {
                        Capsule()
                            .fill(accent)
                            .frame(width: 3)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                    .accessibilityLabel(Text(verbatim: "\(title). \(reason)"))
                    .accessibilityIdentifier("content.backlog.reason.\(movieID.uuidString)")
                    .recommendationFootprint(.backlogReason)
                    .transition(.identity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .fontDesign(display.preferredFontDesign)
        .multilineTextAlignment(.leading)
        .onChange(of: reason) { _, _ in expanded = false }
    }

    private var disclosure: some View {
        Button {
            withAnimation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                expanded.toggle()
            }
        } label: {
            HStack(spacing: display.metrics.chipContentSpacing) {
                Text("Warum?")
                    .fixedSize(horizontal: false, vertical: true)
                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .accessibilityHidden(true)
            }
            .font(.caption.weight(.semibold))
            .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(accent)
        .accessibilityLabel("Warum steht „\(title)“ hier?")
        .accessibilityValue(expanded ? "Geöffnet" : "Geschlossen")
        .accessibilityIdentifier("content.backlog.why.\(movieID.uuidString)")
        .recommendationFootprint(.compactWhy)
    }
}

#if DEBUG && targetEnvironment(simulator)
extension ContentBacklogReasonView {
    init(probingExpanded movieID: UUID, title: String, reason: String) {
        self.init(movieID: movieID, title: title, reason: reason, compact: true)
        _expanded = State(initialValue: true)
    }
}
#endif
