import CoreGraphics
internal import SwiftUI

/// Only this noninteractive part of a chapter supports horizontal paging.
/// A swipe never begins on the transport, a chapter button or a system edge.
struct YearInReviewStorySceneView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let size: YearInReviewStorySize
    let send: (YearInReviewStoryAction) -> Void
    @Environment(\.layoutDirection) private var direction
    @MovieDetailAccessibility private var accessibility
    @State private var entered = false

    var body: some View {
        artwork
            .font(YearInReviewStoryStyle.copy)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .scaleEffect(entered || accessibility.reduceMotion ? 1 : 0.975)
            .onAppear {
                if accessibility.reduceMotion {
                    entered = true
                } else {
                    withAnimation(.easeOut(duration: 0.22)) { entered = true }
                }
            }
            .contentShape(Rectangle())
            .simultaneousGesture(swipe)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: narration))
            .accessibilityIdentifier("yearInReview.story.\(page.scene.rawValue)")
            .yearInReviewFootprint(.storyScene(page.scene))
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 28, coordinateSpace: .local)
            .onEnded { event in
                let delta = event.translation
                guard event.startLocation.x > 24, event.startLocation.x < size.artWidth - 24,
                      abs(delta.width) >= 44, abs(delta.width) > 1.8 * abs(delta.height) else { return }
                let forward = direction == .leftToRight ? delta.width < 0 : delta.width > 0
                if forward && page.scene != page.scenes.last {
                    send(.next)
                } else if !forward && page.scene != page.scenes.first {
                    send(.previous)
                }
            }
    }

    @ViewBuilder private var artwork: some View {
        switch page.scene {
        case .opening:
            VStack(spacing: 10) {
                billing
                title(style.personal ? "Mein Filmjahr" : "Unser Filmjahr")
                YearInReviewStoryNumeralView(value: page.year, style: style, size: size, onFilm: false)
                caption(films)
                cutoff
            }
        case .highlight:
            VStack(spacing: 16) {
                title(style.personal ? "Deine Noten" : "Aus dem Club")
                YearInReviewStoryNumeralView(value: page.highlightCount, style: style, size: size, onFilm: true)
                caption(highlightNoun)
                Text(verbatim: basis)
                cutoff
            }
        case .finale:
            VStack(spacing: 16) {
                title("Zum Mitnehmen")
                YearInReviewStoryCinemaView(year: page.year)
                Text(verbatim: cardHelp)
            }
        }
    }

    private var billing: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkle")
            Text("THE MOVIE CLUB").tracking(1.35)
            Image(systemName: "sparkle")
        }
        .font(YearInReviewStoryStyle.mono)
        .foregroundStyle(style.accent)
    }

    private func title(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.custom("PlayfairDisplay-Italic", size: max(1, min(46, size.artWidth * 0.13)), relativeTo: .title))
    }

    private var cutoff: some View {
        Text(verbatim: page.cutoff)
            .tracking(0.8)
            .textCase(.uppercase)
            .font(YearInReviewStoryStyle.mono)
    }

    private func caption(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.custom("DMSans-Bold", size: 23, relativeTo: .title3))
    }

    private var films: String {
        YearInReviewViewText.films(page.filmCount) + (style.personal ? " mit deinem Beitrag" : " im Club")
    }

    private var highlightNoun: String {
        if style.personal { return page.highlightCount == 1 ? "Film mit eigener Note" : "Filme mit eigener Note" }
        return page.highlightCount == 1 ? "Beitrag" : "Beiträge"
    }

    private var basis: String {
        style.personal ? "Jeder Film mit einer Note von dir zählt einmal." : "Auch ein reiner Text zählt als Beitrag."
    }

    private var cardHelp: String {
        "Wähle bis zu drei Highlights für deine Jahreskarte. Vor dem Teilen kannst du alles noch einmal prüfen."
    }

    private var narration: String {
        switch page.scene {
        case .opening: "\(style.perspective) \(page.year). \(films). \(page.cutoff)."
        case .highlight: "\(style.perspective) \(page.year). \(page.highlightCount) \(highlightNoun). \(basis)"
        case .finale: "Jahreskarte \(page.year). \(cardHelp)"
        }
    }
}
