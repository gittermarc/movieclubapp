internal import SwiftUI

/// The reserved 2:3 slot is identical for missing, loading and loaded artwork.
struct MovieSearchPosterView: View {
    let path: String?
    var size = "w342"
    @EnvironmentObject private var displaySettings: DisplaySettings
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Rectangle()
            .fill(Color(.tertiarySystemFill))
            .aspectRatio(2.0 / 3.0, contentMode: .fit)
            .overlay {
                if let path, let url = URL(string: "https://image.tmdb.org/t/p/\(size)\(path)") {
                    CachedAsyncImage(url: url,
                        transaction: Transaction(animation: accessibility.reduceMotion ? nil : .easeOut(duration: 0.25))) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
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
            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
            .accessibilityHidden(true)
    }

    private var placeholder: some View {
        Image(systemName: "film")
            .font(.title2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
