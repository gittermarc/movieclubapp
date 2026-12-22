internal import SwiftUI

/// The reserved 2:3 slot is identical for missing, loading and loaded artwork.
struct MovieSearchPosterView: View {
    @MovieSearchTheme private var theme
    let path: String?
    var pointSize: CGSize? = nil
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Rectangle()
            .fill(theme.palette?.inset ?? Color(.tertiarySystemFill))
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                if let pointSize {
                    poster(pointSize: pointSize)
                } else {
                    // Measure inside the reserved poster slot, after card padding
                    // and containerRelativeFrame have offered the real width.
                    GeometryReader { geometry in
                        poster(pointSize: geometry.size)
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private func poster(pointSize: CGSize) -> some View {
        if MovieMetadataPresentation.posterURL(path: path, width: .w342) != nil {
            PreparedPosterImage(path: path, pointSize: pointSize,
                transaction: Transaction(animation: accessibility.reduceMotion ? nil : .easeOut(duration: 0.25))) { phase in
                switch phase {
                case .success(let image):
                    image.renderingMode(.original).resizable().scaledToFill()
                        .transition(accessibility.reduceMotion ? .identity : .opacity)
                case .failure:
                    placeholder
                case .empty:
                    Color.clear
                @unknown default:
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Image(systemName: "film")
            .font(.title2)
            .foregroundStyle(theme.metadata)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
