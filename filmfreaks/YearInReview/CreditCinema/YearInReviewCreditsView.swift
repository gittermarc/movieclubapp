import Foundation
internal import SwiftUI

struct YearInReviewCreditsView: View {
    let credits: YearInReviewCreditPage
    let year: Int
    let token: UUID
    let layout: YearInReviewCreditLayout
    let display: YearInReviewPosterDisplay
    let send: (YearInReviewStoryAction) -> Void
    @AccessibilityFocusState private var atSelection: Bool

    var body: some View {
        VStack(spacing: 12) {
            headline
            if credits.roles.count > 1 { rolePicker }
            YearInReviewCreditPortraitPicker(credits: credits, layout: layout, display: display) { id in
                send(.selectCreditPerson(id, token: token))
            }
            selection
                .accessibilityFocused($atSelection)
                .onChange(of: token) { atSelection = true }
            YearInReviewCreditFilms(credits: credits, layout: layout, display: display) { page in
                send(.selectCreditPage(page, token: token))
            }
            if credits.people.count > 1 {
                Text("Tippe auf ein Porträt")
                    .font(YearInReviewStoryStyle.mono)
                    .textCase(.uppercase)
                    .tracking(1)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityHidden(true)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var headline: some View {
        let accent = Text("du!")
            .font(.custom("PlayfairDisplay-Italic", size: layout.headline * 1.13, relativeTo: .title))
            .foregroundStyle(YearInReviewStoryStyle.mint)
        return Text("Schon wieder \(accent)")
            .font(.custom("DMSans-Bold", size: layout.headline, relativeTo: .title))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 3)
            .accessibilityHidden(true)
    }

    private var rolePicker: some View {
        let stack = layout.vertical
            ? AnyLayout(VStackLayout(spacing: 5)) : AnyLayout(HStackLayout(spacing: 6))
        return stack {
            ForEach(credits.roles, id: \.self) { role in
                let current = role == credits.role
                Button {
                    send(.selectCreditRole(role, token: token))
                } label: {
                    HStack(spacing: 5) {
                        if current {
                            Image(systemName: "checkmark").font(.footnote.bold()).accessibilityHidden(true)
                        }
                        Text(verbatim: role.title).font(YearInReviewStoryStyle.label)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(current ? YearInReviewStoryStyle.midnight : YearInReviewStoryStyle.cream)
                    .background(current ? YearInReviewStoryStyle.mint : Color.clear,
                                in: RoundedRectangle(cornerRadius: 22))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: role.title))
                .accessibilityAddTraits(current ? .isSelected : [])
                .accessibilityIdentifier("yearInReview.story.credits.role.\(role.rawValue)")
                .yearInReviewFootprint(.creditRole(role))
            }
        }
        .padding(4)
        .background(YearInReviewStoryStyle.midnight, in: RoundedRectangle(cornerRadius: 26))
    }

    private var tie: String? {
        guard credits.total > 1 else { return nil }
        let count = credits.people.count
        let tie = "Gleichstand · \(credits.total) Personen"
        return credits.total > count ? tie + ", davon \(count) Beispiele" : tie
    }

    private var status: String {
        let portraits = credits.people.filter { display.portraits[$0.id] != nil }.count
        let local = credits.films.filter { display.bitmaps[$0.id] != nil }.count
        let posters = credits.films.count == 1 ? "Plakat" : "Plakaten"
        let faces = credits.people.count == 1 ? "Porträt" : "Porträts"
        return "\(local) von \(credits.films.count) \(posters) · \(portraits) von \(credits.people.count) \(faces)"
    }

    private var selection: some View {
        let title = credits.person.name
        let count = "\(credits.person.filmCount) Filme mit deinem Beitrag"
        let detail = "\(credits.role.title) · \(count)"
        let sameName = Set(credits.people.map(\.name)).count < credits.people.count
        let distinction = sameName ? "Gleiche Namen stehen für verschiedene Personen." : nil
        let parts: [String?] = [String(year), "Schon wieder du!", title, detail, tie, distinction]
        let label = parts.compactMap { $0 }.joined(separator: " · ")
        return VStack(spacing: 5) {
            Text(verbatim: title)
                .font(.custom("DMSans-Bold", size: layout.headline * 0.92, relativeTo: .title2))
            Text(verbatim: detail).font(YearInReviewStoryStyle.copy)
            if let tie {
                Text(verbatim: tie).font(YearInReviewStoryStyle.mono)
                    .foregroundStyle(YearInReviewStoryStyle.mint)
            }
            if let distinction { Text(verbatim: distinction).font(.footnote) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: label))
        .accessibilityValue(Text(verbatim: status))
        .accessibilityIdentifier("yearInReview.story.credits")
        .yearInReviewFootprint(.storyScene(.credits))
    }
}
