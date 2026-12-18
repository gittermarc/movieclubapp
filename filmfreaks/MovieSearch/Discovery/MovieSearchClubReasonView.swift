internal import SwiftUI

/// Keep explanatory text outside the detail button so VoiceOver reads each
/// fact once. Only the disclosure owns its expanded state.
struct MovieSearchClubReasonView: View {
    let movieID: Int
    let explanation: MovieSearchClubExplanation
    @State private var expanded = false
    @EnvironmentObject private var display: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(explanation.summary)
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("discover.club.\(movieID).reason")
                .recommendationFootprint(.searchReason)
            if !explanation.details.isEmpty {
                Button {
                    withAnimation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.18)) {
                        expanded.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(expanded ? "Weniger" : "Mehr dazu")
                            .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .accessibilityHidden(true)
                    }
                    .font(.caption.weight(.semibold))
                    .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .foregroundStyle(accessibility.increasedContrast ? Color.primary : display.tintColor)
                .buttonStyle(.plain)
                .accessibilityLabel("Weitere Gründe")
                .accessibilityValue(expanded ? "Geöffnet" : "Geschlossen")
                .accessibilityIdentifier("discover.club.\(movieID).evidence")
                .recommendationFootprint(.searchEvidence)
                if expanded {
                    ForEach(explanation.details.indices, id: \.self) { index in
                        Text(explanation.details[index])
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("discover.club.\(movieID).evidence.\(index)")
                            .recommendationFootprint(.evidenceLine(index))
                    }
                }
            }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: explanation) { _, _ in expanded = false }
    }
}

#if DEBUG && targetEnvironment(simulator)
extension MovieSearchClubReasonView {
    init(probingExpanded movieID: Int, explanation: MovieSearchClubExplanation) {
        self.init(movieID: movieID, explanation: explanation)
        _expanded = State(initialValue: true)
    }
}
#endif
