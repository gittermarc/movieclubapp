internal import SwiftUI

struct ClubHomeInsightView: View {
    let insight: ClubHomeInsight
    let onOpen: () -> Void
    @EnvironmentObject private var displaySettings: DisplaySettings
    @ClubHomeTheme private var colors

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Ein Blick auf euren Geschmack").font(.headline).accessibilityAddTraits(.isHeader)
            ClubHomeActionRow(action: onOpen) {
                HStack(alignment: .top, spacing: displaySettings.metrics.cardInnerSpacing) {
                    Image(systemName: symbol).foregroundStyle(colors.accent)
                        .font(.title3).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(description).font(.subheadline)
                        Text(sampleDescription).font(.caption).foregroundStyle(colors.details)
                        Label("Geschmacksdynamik ansehen", systemImage: "chart.xyaxis.line")
                            .font(.subheadline).foregroundStyle(.tint)
                    }
                }
            }
            .padding(displaySettings.metrics.cardPadding)
            .background(colors.soft,
                in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("shell.club.insight")
        }
    }

    private var symbol: String {
        switch insight {
        case .tasteTwins: return "person.2"
        case .frictionPair: return "arrow.left.arrow.right"
        case .strictestReviewer: return "arrow.down.right"
        case .mostGenerousReviewer: return "arrow.up.right"
        case .hotTakeReviewer: return "flame"
        }
    }

    private var description: String {
        switch insight {
        case .tasteTwins(let pair):
            return "\(pair.firstReviewerName) und \(pair.secondReviewerName) sind eure Geschmackszwillinge."
        case .frictionPair(let pair):
            return "\(pair.firstReviewerName) und \(pair.secondReviewerName) liegen mit ihren Bewertungen am weitesten auseinander."
        case .strictestReviewer(let reviewer):
            return "\(reviewer.reviewerName) bewertet im Gruppenvergleich am strengsten."
        case .mostGenerousReviewer(let reviewer):
            return "\(reviewer.reviewerName) bewertet im Gruppenvergleich am großzügigsten."
        case .hotTakeReviewer(let reviewer):
            return "\(reviewer.reviewerName) hat \(reviewer.hotTakeCount) Hot Takes unter \(reviewer.comparableRatingsCount) vergleichbaren Bewertungen."
        }
    }

    private var sampleDescription: String {
        switch insight {
        case .tasteTwins, .frictionPair:
            return "Basis: \(insight.sampleCount) gemeinsam bewertete Filme."
        case .strictestReviewer, .mostGenerousReviewer, .hotTakeReviewer:
            return "Basis: \(insight.sampleCount) mit der Gruppe vergleichbare Bewertungen."
        }
    }
}
