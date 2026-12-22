internal import SwiftUI

struct YearInReviewStoryFooterView: View {
    let page: YearInReviewStoryPage
    let style: YearInReviewStoryStyle
    let size: YearInReviewStorySize
    let send: (YearInReviewStoryAction) -> Void

    private var layout: AnyLayout {
        size.stacksControls ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 10))
    }

    var body: some View {
        if page.chaptersOpen {
            YearInReviewStoryButtonView(label: "Zum Kapitel zurück", symbol: "arrow.backward", id: "backToScene",
                                        accent: style.accent, primary: true) { send(.hideChapters) }
                .yearInReviewFootprint(.storyBackToScene)
        } else {
            VStack(spacing: 6) {
                layout {
                    if page.scene != page.scenes.first {
                        YearInReviewStoryIconView(symbol: "arrow.backward", label: "Vorheriges Kapitel",
                                                  id: "previous", outlined: true) { send(.previous) }
                            .yearInReviewFootprint(.storyPrevious)
                    }
                    if page.scene != page.scenes.last {
                        let skip = page.quiz?.revealed == false || page.memory?.revealed == false
                        YearInReviewStoryButtonView(label: skip ? "Überspringen" : "Weiter",
                                                    symbol: "arrow.forward", id: "next",
                                                    accent: style.accent, primary: !skip) { send(.next) }
                            .yearInReviewFootprint(.storyNext)
                    }
                    if page.scene == .finale {
                        YearInReviewStoryButtonView(label: "Zur Jahreskarte", symbol: "ticket", id: "card",
                                                    accent: style.accent, primary: true) { send(.openCard) }
                            .yearInReviewFootprint(.storyCard)
                    }
                }
                layout {
                    if page.memory?.canRetry == true {
                        YearInReviewStoryButtonView(label: "Noch einmal raten", symbol: "arrow.counterclockwise",
                                                    id: "retryMemory", accent: style.accent) {
                            send(.retryMemory(token: page.reel.token))
                        }
                        .yearInReviewFootprint(.storyRetryMemory)
                    }
                    if page.scene == page.scenes.last {
                        YearInReviewStoryButtonView(label: "Noch einmal", symbol: "arrow.counterclockwise",
                                                    id: "restart", accent: style.accent) { send(.restart) }
                            .yearInReviewFootprint(.storyRestart)
                    }
                    YearInReviewStoryButtonView(label: "Alle Zahlen", symbol: "chart.bar", id: "allNumbers",
                                                accent: style.accent) { send(.allNumbers) }
                        .yearInReviewFootprint(.storyAllNumbers)
                }
            }
        }
    }
}
