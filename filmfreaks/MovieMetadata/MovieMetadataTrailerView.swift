internal import SwiftUI

/// Trailer artwork never covers the playback controls, including at large text sizes.
struct MovieMetadataTrailerView: View {
    @MovieDetailTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    let previewURL: URL?
    let trailerWatchURL: URL?
    @Binding var isTrailerSafariShown: Bool

    var body: some View {
        MovieDetailSectionCard(title: "Trailer") {
            VStack(alignment: .leading, spacing: 12) {
                if let trailerWatchURL {
                    if let previewURL {
                        Rectangle()
                            .fill(theme.palette?.inset ?? Color(.tertiarySystemFill))
                            .aspectRatio(16.0 / 9.0, contentMode: .fit)
                            .overlay {
                                CachedAsyncImage(url: previewURL) { phase in
                                    switch phase {
                                    case .success(let image): image.renderingMode(.original).resizable().scaledToFill()
                                    case .empty: ProgressView()
                                    case .failure: Image(systemName: "film").foregroundStyle(theme.metadata)
                                    @unknown default: Image(systemName: "film").foregroundStyle(theme.metadata)
                                    }
                                }
                            }
                            .clipShape(RoundedRectangle(cornerRadius: displaySettings.posterCornerRadius))
                            .accessibilityHidden(true)
                    }
                    Button {
                        isTrailerSafariShown = true
                    } label: {
                        Label("Trailer abspielen", systemImage: "play.circle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .appearanceSecondaryAction()
                    .accessibilityHint("Öffnet den Trailer in der App über YouTube.")
                    .accessibilityIdentifier("movie.detail.trailer.open")

                    Link(destination: trailerWatchURL) {
                        Label("In YouTube öffnen", systemImage: "arrow.up.right.square")
                            .font(.subheadline)
                            .frame(minHeight: 44, alignment: .leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityIdentifier("movie.detail.trailer.external")
                } else {
                    Label("Trailer nicht verfügbar.", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                }
                Text("Beim Abspielen wird ein YouTube-Video geöffnet. Dabei kann eine Verbindung zu YouTube/Google hergestellt und personenbezogene Daten (z. B. IP-Adresse) übertragen werden.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
                Link("Google/YouTube Datenschutzerklärung", destination: URL(string: "https://policies.google.com/privacy")!)
                    .font(.caption)
                    .frame(minHeight: 44, alignment: .leading)
            }
        }
    }
}
