import CoreGraphics
internal import SwiftUI

struct YearInReviewDisputeView: View {
    let dispute: YearInReviewDispute
    let layout: YearInReviewClubLayout
    let display: YearInReviewPosterDisplay

    private var solo: Bool { layout.page.club?.disputeCount == 1 }
    private var film: YearInReviewPosterFilm { dispute.film }

    private var spread: String {
        let value = YearInReviewViewText.number(dispute.deviation)
        return value == "0" ? "Streuung unter 0,001" : "Streuung " + value
    }

    private var basis: String { "\(dispute.voteCount) Einzelnoten · \(spread)" }

    private var votes: [String] {
        dispute.votes.map { YearInReviewViewText.number($0) }
    }

    private var date: String {
        "\(film.day). \(YearInReviewViewText.month(film.month)) \(layout.page.year)"
    }

    var label: String {
        let numbers = votes.isEmpty ? "" : ". " + votes.joined(separator: ", ")
        return "\(film.title). \(date). \(basis)" + numbers
    }

    var body: some View {
        VStack(spacing: 7) {
            YearInReviewPosterView(film: film, image: display.image(for: film),
                                  width: layout.posterWidth, position: 1)
                .shadow(color: .black.opacity(0.55), radius: 11, y: 7)
                .padding(.bottom, 4)
            YearInReviewClubTitle(text: film.title, layout: layout, solo: solo)
            if !dispute.votes.isEmpty { numbers(votes) }
            Text(verbatim: basis).font(YearInReviewStoryStyle.copy)
            Text(verbatim: date).font(YearInReviewStoryStyle.mono)
        }
    }

    /// Keep a decimal comma inside the number. The separate chips are a
    /// small, anonymous set of exactly this film's individual values.
    private func numbers(_ values: [String]) -> some View {
        let stack = layout.size.textSize > .large || layout.size.artWidth < 244
        let columns = stack ? 1 : max(1, min(3, values.count))
        let rows = (values.count + columns - 1) / columns
        return VStack(spacing: 6) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 6) {
                    let start = row * columns
                    let end = min(start + columns, values.count)
                    ForEach(start..<end, id: \.self) { index in
                        Text(verbatim: values[index])
                            .font(.custom("DMSans-Bold", size: 19, relativeTo: .title3))
                            .monospacedDigit()
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .frame(minWidth: 42, minHeight: 42)
                            .overlay { Capsule().strokeBorder(YearInReviewClubInk.gold, lineWidth: 1.2) }
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
