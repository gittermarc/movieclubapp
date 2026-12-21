import CoreGraphics

/// One scale for layout and image preparation. Dimensions depend on the
/// number of admitted films, never on the number of pictures already found.
nonisolated struct YearInReviewPosterLayout {
    let width: CGFloat
    let count: Int

    var posterWidth: CGFloat {
        let fraction: CGFloat
        switch count {
        case 1: fraction = 0.46
        case 2: fraction = 0.43
        case 3: fraction = 0.38
        case 4: fraction = 0.34
        default: fraction = 0.305
        }
        return max(1, width * fraction)
    }

    var fanHeight: CGFloat { posterWidth * (count == 1 ? 1.54 : 1.96) }

    func offset(at position: Int) -> CGFloat {
        CGFloat(position) - CGFloat(count - 1) * 0.5
    }

    var horizontalStep: CGFloat {
        let half = CGFloat(max(1, count - 1)) * 0.5
        return min(posterWidth * 0.85, max(0, width * 0.5 - posterWidth * 0.63) / half)
    }

    var stripWidth: CGFloat {
        // The last page does not expand to fill empty slots with copies.
        // Three slots always fit, including gaps and the perforated border.
        let gaps = CGFloat(max(0, count - 1)) * 6
        return max(1, min(width * 0.38, (width - 28 - gaps) / CGFloat(max(1, count))))
    }
}
