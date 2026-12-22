import CoreGraphics
internal import SwiftUI

struct YearInReviewClubHeading: View {
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var page: YearInReviewStoryPage { layout.page }
    private var club: YearInReviewClubScenes? { page.club }

    private var answer: String? {
        guard let correct = page.quiz?.correct else { return nil }
        return correct ? "Richtig getippt!" : "Knapp daneben!"
    }

    private var coverage: String {
        "Filme mit bekanntem Genre · \(club?.coveredFilmCount ?? 0) von \(page.filmCount)"
    }

    private var awardTitle: String {
        club?.awardCount == 1 ? "Euer Spitzenfilm" : "Eure Spitzenfilme"
    }

    private var tie: String? {
        let count: Int
        switch page.scene {
        case .quiz: count = club?.disputeCount ?? 0
        case .genres: count = club?.genreCount ?? 0
        case .award: count = club?.awardCount ?? 0
        default: return nil
        }
        guard count > 1 else { return nil }
        let limit = YearInReviewClubRules.exampleLimit
        let noun = page.scene == .genres ? "Genres" : "Filme"
        let summary = "Gleichstand · \(count) \(noun)"
        return count > limit ? summary + ", davon \(limit) Beispiele" : summary
    }

    private let overlap = "Ein Film kann zu mehreren Genres zählen."
    private let explanation = "Hier streuen eure Einzelnoten am stärksten."

    var label: String {
        var parts = [String(page.year)]
        switch page.scene {
        case .quiz where layout.isQuestion:
            parts.append("Wo wart ihr euch am wenigsten einig?")
        case .quiz:
            if let answer { parts.append(answer) }
            parts.append("Hier wart ihr euch am wenigsten einig.")
            parts.append(explanation)
        case .genres:
            parts += ["Unsere Filmwelt", "Am häufigsten im Programm", coverage, overlap]
        case .award:
            parts.append(awardTitle)
        default:
            break
        }
        if let tie { parts.append(tie) }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 7) {
            switch page.scene {
            case .quiz:
                if !layout.isQuestion, let answer { eyebrow(answer) }
                headline(layout.isQuestion ? "Wo wart ihr euch" : "Hier wart ihr euch",
                         italic: layout.isQuestion ? "am wenigsten einig?" : "am wenigsten einig.")
                if !layout.isQuestion { Text(verbatim: explanation).font(.footnote) }
            case .genres:
                headline("Am häufigsten", italic: "im Programm")
                Text(verbatim: coverage).font(YearInReviewStoryStyle.label)
                Text(verbatim: overlap).font(.footnote)
            case .award:
                if let club, club.awardCount == 1, let winner = club.awards.first {
                    YearInReviewAwardStage(layout: layout, film: winner.film, score: winner.rating.value,
                                           display: display)
                    eyebrow(awardTitle)
                } else {
                    headline("Eure", italic: "Spitzenfilme")
                }
            default:
                EmptyView()
            }
            if let tie { Text(verbatim: tie).font(YearInReviewStoryStyle.label) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func eyebrow(_ text: String) -> some View {
        Text(verbatim: text)
            .tracking(1.3)
            .textCase(.uppercase)
            .font(YearInReviewStoryStyle.mono)
            .foregroundStyle(YearInReviewClubInk.gold)
    }

    private func headline(_ line: String, italic: String) -> some View {
        let size = max(20, min(30, layout.size.artWidth * 0.075))
        return VStack(spacing: 0) {
            Text(verbatim: line)
                .font(.custom("DMSans-Bold", size: size, relativeTo: .title2))
            Text(verbatim: italic)
                .font(.custom("PlayfairDisplay-Italic", size: size * 1.18, relativeTo: .title))
                .foregroundStyle(YearInReviewClubInk.gold)
                .padding(.bottom, 4)
        }
        .padding(.horizontal, 4)
    }
}
