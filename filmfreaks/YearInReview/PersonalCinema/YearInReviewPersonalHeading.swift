import CoreGraphics
internal import SwiftUI

/// The question can present just the film, viewing date and tie count.
/// A result heading never substitutes the first example for an entire tie.
struct YearInReviewPersonalHeading: View {
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var page: YearInReviewStoryPage { layout.page }
    private var personal: YearInReviewPersonalScenes? { page.personal }
    private var twinTitle: String { personal?.twinCount == 1 ? "Dein Filmzwilling" : "Deine Filmzwillinge" }
    private var awardTitle: String {
        page.highlightCount == 1 ? "Dein einziger Film mit Note" : "Deine höchste Note"
    }

    private var response: String? {
        guard let correct = page.memory?.correct else { return nil }
        return correct ? "Richtig getippt!" : "Daneben!"
    }

    private var question: String? {
        guard let memory = page.memory, !memory.revealed else { return nil }
        return "Was hast du ‚\(memory.film.title)‘ gegeben?"
    }

    private var tie: String? {
        let count: Int
        switch page.scene {
        case .memory: count = personal?.gapCount ?? page.memory?.gapCount ?? 0
        case .twin: count = personal?.twinCount ?? 0
        case .personalAward: count = personal?.awardCount ?? 0
        default: return nil
        }
        guard count > 1 else { return nil }
        let noun = page.scene == .twin ? "Mitglieder" : "Filme"
        let summary = "Gleichstand · \(count) \(noun)"
        let limit = YearInReviewClubRules.exampleLimit
        if question != nil { return summary + " mit gleich großem Abstand" }
        return count > limit ? summary + ", davon \(limit) Beispiele" : summary
    }

    var label: String {
        var lines = [String(page.year)]
        switch page.scene {
        case .memory:
            if let question, let film = page.memory?.film {
                lines += ["Weißt du noch?", question, layout.viewingDate(film)]
            } else {
                if let response { lines.append(response) }
                lines.append("Dein größter Abstand")
            }
        case .twin: lines.append(twinTitle)
        case .personalAward: lines.append(awardTitle)
        default: break
        }
        if let tie { lines.append(tie) }
        return lines.joined(separator: " · ")
    }

    var body: some View {
        VStack(spacing: 8) {
            switch page.scene {
            case .memory:
                memoryHeading
            case .twin:
                YearInReviewTwinReels(width: min(292, layout.size.artWidth * 0.79))
                caption(twinTitle)
            case .personalAward:
                if let personal, personal.awardCount == 1, let winner = personal.awards.first {
                    YearInReviewAwardStage(layout: layout, film: winner.film, score: winner.score.value,
                                           display: display)
                }
                caption(awardTitle)
            default:
                EmptyView()
            }
            if let tie { Text(verbatim: tie).font(YearInReviewStoryStyle.label) }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var memoryHeading: some View {
        if let question, let film = page.memory?.film {
            YearInReviewAwardStage(layout: layout, film: film, score: nil, display: display)
            caption(layout.viewingDate(film))
            let size = max(20, min(32, layout.size.artWidth * 0.082))
            Text(verbatim: question)
                .font(.custom("DMSans-Bold", size: size, relativeTo: .title2))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 4)
        } else {
            if let personal, personal.gapCount == 1, let winner = personal.gaps.first {
                YearInReviewAwardStage(layout: layout, film: winner.film, score: nil, display: display)
            }
            if let response { Text(verbatim: response).font(YearInReviewStoryStyle.label) }
            caption("Dein größter Abstand")
        }
    }

    private func caption(_ line: String) -> some View {
        Text(verbatim: line)
            .tracking(1.1)
            .font(YearInReviewStoryStyle.mono)
            .textCase(.uppercase)
            .foregroundStyle(YearInReviewStoryStyle.mint)
            .fixedSize(horizontal: false, vertical: true)
    }
}

extension YearInReviewClubLayout {
    func viewingDate(_ film: YearInReviewPosterFilm) -> String {
        "Sichtung am \(film.day). \(YearInReviewViewText.month(film.month)) \(page.year)"
    }
}
