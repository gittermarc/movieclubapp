import CoreGraphics
import Foundation
internal import SwiftUI

struct YearInReviewCreditPortraitPicker: View {
    let credits: YearInReviewCreditPage
    let layout: YearInReviewCreditLayout
    let display: YearInReviewPosterDisplay
    let choose: (Int) -> Void

    private var selected: Int { credits.people.firstIndex { $0.id == credits.person.id } ?? 0 }
    private var others: [Int] { credits.people.indices.filter { $0 != selected } }

    var body: some View {
        if credits.people.count == 1 {
            face(credits.person, current: true)
        } else if layout.vertical {
            VStack(spacing: 12) {
                button(selected)
                ForEach(others, id: \.self) { index in
                    VStack(spacing: 4) {
                        button(index)
                        Text(verbatim: credits.people[index].name)
                            .font(YearInReviewStoryStyle.label)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityHidden(true)
                    }
                }
            }
        } else {
            // Reserve matching side slots so the centre never moves. With
            // two names a small glint balances the free side of the stage.
            HStack(spacing: 6) {
                if let first = others.first, others.count == 2 || first < selected {
                    button(first)
                } else { glint }
                button(selected)
                if let last = others.last, others.count == 2 || last > selected {
                    button(last)
                } else { glint }
            }
        }
    }

    private var glint: some View {
        HStack(spacing: 5) {
            Rectangle().frame(width: layout.secondary * 0.22, height: 1)
            Image(systemName: "sparkle").font(.system(size: 12))
            Rectangle().frame(width: layout.secondary * 0.22, height: 1)
        }
        .frame(width: layout.secondary)
        .foregroundStyle(YearInReviewStoryStyle.mint)
        .accessibilityHidden(true)
    }

    private func button(_ index: Int) -> some View {
        let person = credits.people[index]
        let current = person.id == credits.person.id
        let label = "\(person.name), \(credits.role.title), \(person.filmCount) Filme mit deinem Beitrag"
        let ambiguous = credits.people.filter { $0.name == person.name }.count > 1
        let text = ambiguous ? label + ", Beispiel \(index + 1)" : label
        return Button {
            choose(person.id)
        } label: {
            face(person, current: current)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: text))
        .accessibilityHint(current ? "Ausgewählte Person" : "Zeigt die Filme dieser Person.")
        .accessibilityAddTraits(current ? .isSelected : [])
        .accessibilityIdentifier("yearInReview.story.credits.person.\(index)")
        .yearInReviewFootprint(.creditPerson(index))
    }

    private func face(_ person: YearInReviewPerson, current: Bool) -> some View {
        YearInReviewCreditFace(name: person.name, image: display.portrait(for: person),
                               diameter: current ? layout.diameter : layout.secondary, current: current)
    }
}
