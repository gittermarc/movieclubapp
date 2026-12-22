internal import SwiftUI

/// The URL, cache identity, request scale and 260 pt slot are independent of
/// card style. A missing path does not start an image request.
struct PersonDetailPortrait: View {
    let path: String?
    @MovieDetailTheme private var theme
    @Environment(\.movieClubAppearance) private var appearance

    var body: some View {
        if let path, !path.isEmpty, let url = URL(string: "https://image.tmdb.org/t/p/w500\(path)") {
            CachedAsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(height: 260)
                        .background(theme.palette?.inset ?? Color.gray.opacity(0.08))
                case .empty:
                    placeholder(failed: false)
                case .failure:
                    placeholder(failed: true)
                @unknown default:
                    placeholder(failed: true)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: theme.palette == nil ? 18 : appearance?.settings.cardCornerRadius ?? 18))
            .accessibilityHidden(true)
        }
    }

    private func placeholder(failed: Bool) -> some View {
        Rectangle()
            .fill(theme.palette?.inset ?? Color.gray.opacity(0.2))
            .frame(maxWidth: .infinity)
            .frame(height: 260)
            .overlay {
                if failed {
                    Image(systemName: "person.crop.rectangle")
                        .font(.largeTitle)
                        .foregroundStyle(theme.metadata)
                }
            }
    }
}
