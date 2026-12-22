internal import SwiftUI

struct MovieRouletteSpinStripView: View {
    @MovieNightTheme private var theme
    let displayCandidates: [MovieRouletteCandidate]
    let activeDisplayIndex: Int
    let isSpinning: Bool
    let winningCandidateId: UUID?
    let sourceTitle: String
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var textSize
    @MovieDetailAccessibility private var accessibility
    @ScaledMetric(relativeTo: .body) private var minimumTrackWidth: CGFloat = 320

    private var presentation: MovieRouletteStagePresentation {
        MovieRouletteStagePresentation(displayCandidates: displayCandidates,
            activeDisplayIndex: activeDisplayIndex, isSpinning: isSpinning,
            winningCandidateId: winningCandidateId)
    }

    var body: some View {
        Group {
            if accessibility.reduceMotion || textSize.isAccessibilitySize || displayCandidates.isEmpty {
                quietStage
            } else {
                ViewThatFits(in: .horizontal) {
                    animatedStrip.frame(minWidth: minimumTrackWidth)
                    quietStage
                }
            }
        }
        .transaction { transaction in
            if accessibility.reduceMotion {
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        }
    }

    private var quietStage: some View {
        MovieRouletteQuietStageView(presentation: presentation, sourceTitle: sourceTitle)
    }

    private var animatedStrip: some View {
        let usualMarker = accessibility.increasedContrast ? Color.primary : displaySettings.tintColor
        return MovieRouletteTrackLayout(position: CGFloat(activeDisplayIndex)) {
            ForEach(Array(displayCandidates.enumerated()), id: \.offset) { _, candidate in
                MovieRouletteStripCandidateView(candidate: candidate, sourceTitle: sourceTitle,
                    isWinner: candidate.id == winningCandidateId)
            }
        }
        .animation(.easeOut(duration: MovieRouletteSpinEngine.animationDuration), value: activeDisplayIndex)
        .movieNightCardSurface()
        .clipped()
        .mask {
            if accessibility.reduceTransparency || accessibility.increasedContrast {
                Rectangle()
            } else {
                GeometryReader { proxy in
                    let layout = MovieRouletteSpinStripLayout.metrics(for: proxy.size)
                    LinearGradient(stops: [.init(color: .clear, location: 0),
                        .init(color: .black, location: layout.leadingFadeStop),
                        .init(color: .black, location: layout.trailingFadeStart),
                        .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing)
                }
            }
        }
        .overlay {
            VStack {
                Image(systemName: "arrowtriangle.down.fill")
                Spacer(minLength: 0)
                Image(systemName: "arrowtriangle.up.fill")
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(theme.palette?.controlOutline ?? usualMarker)
            .padding(.vertical, 8)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
        .clipShape(RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([presentation.title, presentation.candidate?.title,
            presentation.candidate?.year, sourceTitle].compactMap { $0 }.joined(separator: ", "))
        .accessibilityIdentifier("movieNight.roulette.animatedStage")
        .accessibilityValue(presentation.phase.rawValue)
    }
}

struct MovieRouletteSpinStripLayout {
    let cardWidth: CGFloat
    let spacing: CGFloat
    let step: CGFloat
    let horizontalInset: CGFloat
    let viewportWidth: CGFloat
    let fadeWidth: CGFloat

    var totalCardWidth: CGFloat {
        cardWidth + 24
    }

    var leadingFadeStop: CGFloat {
        guard viewportWidth > 0 else { return 0 }
        return min(0.18, fadeWidth / viewportWidth)
    }

    var trailingFadeStart: CGFloat {
        max(leadingFadeStop, 1 - leadingFadeStop)
    }

    var centeredOffset: CGFloat {
        (viewportWidth / 2) - (totalCardWidth / 2)
    }

    static func metrics(for size: CGSize) -> MovieRouletteSpinStripLayout {
        let isWide = size.width >= 700
        let cardWidth = isWide ? 154 : min(138, max(96, size.width * 0.28))
        let spacing: CGFloat = isWide ? 18 : 14
        let horizontalInset: CGFloat = isWide ? 22 : 16
        let viewportWidth = max(0, size.width - (horizontalInset * 2))
        let fadeWidth: CGFloat = isWide ? 56 : 44
        let step = cardWidth + 24 + spacing

        return MovieRouletteSpinStripLayout(
            cardWidth: cardWidth,
            spacing: spacing,
            step: step,
            horizontalInset: horizontalInset,
            viewportWidth: viewportWidth,
            fadeWidth: fadeWidth
        )
    }
}

