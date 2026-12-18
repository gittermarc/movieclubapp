internal import SwiftUI

struct MovieSearchSkeletonResultsView: View {
    let keyboardHeight: CGFloat
    let keyboardAnimationDuration: Double
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        ScrollView {
            LazyVStack(spacing: displaySettings.metrics.rowHStackSpacing) {
                ForEach(0..<6, id: \.self) { _ in
                    HStack(spacing: 12) {
                        Rectangle().frame(width: MovieSearchUI.posterWidth, height: MovieSearchUI.posterHeight)
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 6).frame(height: 16)
                            RoundedRectangle(cornerRadius: 6).frame(maxWidth: 160).frame(height: 12)
                        }
                    }
                    .foregroundStyle(Color(.tertiarySystemFill))
                    .modifier(MovieSearchSurface())
                }
            }
            .padding(.horizontal)
            .padding(.bottom, keyboardHeight + 8)
            .animation(accessibility.reduceMotion ? nil : .easeOut(duration: keyboardAnimationDuration), value: keyboardHeight)
        }
        .modifier(MovieSearchSkeletonMotion())
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

struct MovieSearchRecommendationsSkeletonView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Vorschläge werden geladen")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                MovieSearchRecommendationsSkeletonStrip()
            }
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}

/// Placeholders only. The recommendation row keeps its own scroll view.
struct MovieSearchRecommendationsSkeletonStrip: View {
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
            ForEach(0..<6, id: \.self) { _ in
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Rectangle().aspectRatio(2.0 / 3.0, contentMode: .fit)
                    RoundedRectangle(cornerRadius: 6).frame(height: 16)
                    RoundedRectangle(cornerRadius: 6).frame(height: 12)
                    RoundedRectangle(cornerRadius: 6).frame(height: 44)
                }
                .foregroundStyle(Color(.tertiarySystemFill))
                .modifier(MovieSearchSurface())
                .modifier(MovieSearchDiscoveryCardWidth())
            }
        }
        .padding(.horizontal)
        .modifier(MovieSearchSkeletonMotion())
    }
}

private struct MovieSearchSkeletonMotion: ViewModifier {
    @MovieDetailAccessibility private var accessibility
    @State private var pulse = false

    func body(content: Content) -> some View {
        content
            .opacity(accessibility.reduceMotion ? 1 : (pulse ? 0.55 : 0.85))
            .animation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = !accessibility.reduceMotion }
            .onChange(of: accessibility.reduceMotion) { _, reduced in pulse = !reduced }
            .onDisappear { pulse = false }
    }
}
