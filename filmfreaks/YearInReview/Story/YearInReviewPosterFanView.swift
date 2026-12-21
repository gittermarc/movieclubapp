import CoreGraphics
import Foundation
internal import SwiftUI

/// A bounded snapshot of the current, already checked slots. An empty
/// image never changes a slot's title or its position in the composition.
@MainActor
struct YearInReviewPosterGallery {
    let films: [YearInReviewPosterFilm]
    let images: [Image?]

    init(reel: YearInReviewReel, display: YearInReviewPosterDisplay) {
        films = reel.films
        images = reel.films.map { display.image(for: $0) }
    }

    var status: String {
        let found = images.compactMap { $0 }.count
        return "\(found) von \(films.count) " + (films.count == 1 ? "Plakat" : "Plakaten")
    }

    var titles: String { films.map(\.title).joined(separator: ", ") }
}

struct YearInReviewPosterFanView: View {
    let layout: YearInReviewPosterLayout
    let gallery: YearInReviewPosterGallery
    let animate: Bool
    let accent: Color
    @MovieDetailAccessibility private var accessibility
    @State private var opened = false

    private var spread: CGFloat { animate && !opened && !accessibility.reduceMotion ? 0 : 1 }

    var body: some View {
        ZStack {
            if layout.count == 1 { premiere }
            ForEach(Array(gallery.films.enumerated()), id: \.element.id) { index, film in
                poster(film, at: index)
            }
        }
        .frame(width: layout.width, height: layout.fanHeight)
        .contentShape(Rectangle())
        .onAppear {
            guard !opened else { return }
            if animate && !accessibility.reduceMotion {
                withAnimation(.easeOut(duration: 0.56)) { opened = true }
            } else {
                opened = true
            }
        }
    }

    private func poster(_ film: YearInReviewPosterFilm, at index: Int) -> some View {
        let offset = layout.offset(at: index)
        let width = layout.posterWidth
        let depth = abs(offset)
        let height = layout.count == 1 ? 0 : (depth * 0.13 - 0.1) * width
        let edge: CGFloat = depth < 1 ? 0 : (offset < 0 ? -1 : 1)
        return YearInReviewPosterView(film: film, image: gallery.images[index],
                                      width: width, position: index, spine: edge)
            .shadow(color: .black.opacity(0.55), radius: width * 0.06, x: 0, y: width * 0.04)
            .scaleEffect((1 - depth * 0.07) * (0.9 + spread * 0.1))
            .rotationEffect(.degrees(Double(offset * 10 * spread)))
            .offset(x: offset * layout.horizontalStep * spread, y: height * spread)
            .zIndex(5 - Double(depth))
    }

    private var premiere: some View {
        HStack {
            Image(systemName: "laurel.leading")
            Spacer()
            Image(systemName: "laurel.trailing")
        }
        .font(.system(size: layout.width * 0.167, weight: .light))
        .foregroundStyle(accent)
        .padding(.horizontal, layout.width * 0.055)
        .accessibilityHidden(true)
    }
}
