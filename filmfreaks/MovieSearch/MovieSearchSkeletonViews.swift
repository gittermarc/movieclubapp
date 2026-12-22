internal import SwiftUI

struct MovieSearchSkeletonResultsView: View {
    @MovieSearchTheme private var theme
    let keyboardHeight: CGFloat
    let keyboardAnimationDuration: Double
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        ScrollView {
            LazyVStack(spacing: displaySettings.metrics.rowHStackSpacing) {
                ForEach(0..<6, id: \.self) { _ in
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius)
                            .frame(width: MovieSearchUI.posterWidth, height: MovieSearchUI.posterHeight)
                        VStack(alignment: .leading, spacing: 8) {
                            RoundedRectangle(cornerRadius: 6).frame(height: 16)
                            RoundedRectangle(cornerRadius: 6).frame(maxWidth: 160).frame(height: 12)
                        }
                    }
                    .foregroundStyle(theme.skeleton)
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
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
            Text("Vorschläge werden geladen")
                .font(.caption)
                .foregroundStyle(theme.metadata)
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
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings

    var body: some View {
        HStack(alignment: .top, spacing: displaySettings.metrics.rowHStackSpacing) {
            ForEach(0..<6, id: \.self) { _ in
                VStack(alignment: .leading, spacing: displaySettings.metrics.cardInnerSpacing) {
                    RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius)
                        .aspectRatio(2.0 / 3.0, contentMode: .fit)
                    RoundedRectangle(cornerRadius: 6).frame(height: 16)
                    RoundedRectangle(cornerRadius: 6).frame(height: 12)
                    RoundedRectangle(cornerRadius: 6).frame(height: 44)
                }
                .foregroundStyle(theme.skeleton)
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
        let still = accessibility.reduceMotion || accessibility.increasedContrast || accessibility.reduceTransparency
        content
            .opacity(still ? 1 : (pulse ? 0.55 : 0.85))
            .animation(still ? nil : .easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
            .onAppear { pulse = !still }
            .onChange(of: still) { _, reduced in pulse = !reduced }
            .onDisappear { pulse = false }
    }
}
