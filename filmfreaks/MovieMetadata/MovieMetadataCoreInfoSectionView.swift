internal import SwiftUI

/// Short facts stay visible; the longer metadata sections follow separately.
struct MovieMetadataCoreInfoSectionView: View {
    @MovieDetailTheme private var theme
    let runtimeText: String?
    let genreNames: [String]
    let director: String?
    var onTapDirector: (() -> Void)? = nil

    var body: some View {
        if runtimeText != nil || director != nil || !genreNames.isEmpty {
            MovieDetailSectionCard(title: "Kurz zum Film") {
                VStack(alignment: .leading, spacing: 10) {
                    if let director {
                        if let onTapDirector {
                            Button(action: onTapDirector) {
                                Label("Regie: \(director)", systemImage: "person.crop.rectangle")
                                    .foregroundStyle(theme.action)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Öffnet die Personeninformationen.")
                            .accessibilityIdentifier("detail.director.open")
                        } else {
                            Label("Regie: \(director)", systemImage: "person.crop.rectangle")
                        }
                    }
                    if !genreNames.isEmpty {
                        Label(genreNames.joined(separator: " · "), systemImage: "film")
                    }
                    if let runtimeText {
                        Label("Laufzeit: \(runtimeText)", systemImage: "clock")
                    }
                }
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityIdentifier("detail.coreInfo")
        }
    }
}
