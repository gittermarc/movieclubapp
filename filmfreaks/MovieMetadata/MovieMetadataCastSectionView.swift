internal import SwiftUI

struct MovieMetadataCastSectionView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let castList: [TMDbCast]
    let onTapPerson: (Int, String, String?) -> Void

    var body: some View {
        if !castList.isEmpty {
            MovieDetailDisclosureSection(
                title: "Besetzung", systemImage: "person.2",
                accessibilityIdentifier: "movie.detail.disclosure.cast"
            ) {
                LazyVGrid(
                    columns: [GridItem(dynamicTypeSize.isAccessibilitySize ? .flexible(minimum: 0) : .adaptive(minimum: 190), alignment: .top)],
                    alignment: .leading, spacing: 10
                ) {
                    ForEach(castList, id: \.id) { person in
                        Button {
                            onTapPerson(person.id, person.name, person.character)
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                MovieMetadataCastAvatarView(profilePath: person.profile_path)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(person.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    if let role = person.character?.trimmingCharacters(in: .whitespacesAndNewlines), !role.isEmpty {
                                        Text(role)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(10)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .background(displaySettings.tintSoftBackground, in: RoundedRectangle(cornerRadius: displaySettings.cardCornerRadius))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(person.name + (person.character.map { ", \($0)" } ?? ""))
                        .accessibilityHint("Öffnet die Personeninformationen.")
                        .accessibilityIdentifier("movie.detail.person.\(person.id)")
                    }
                }
            }
        }
    }
}

private struct MovieMetadataCastAvatarView: View {
    let profilePath: String?

    var body: some View {
        Group {
            if let url = MovieMetadataPresentation.imageURL(path: profilePath, width: .w92) {
                CachedAsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image): image.resizable().scaledToFill()
                    case .empty: fallback.overlay { ProgressView().controlSize(.mini) }
                    case .failure: fallback
                    @unknown default: fallback
                    }
                }
            } else {
                fallback
            }
        }
        .frame(width: 36, height: 36)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }

    private var fallback: some View {
        Circle().fill(Color(.tertiarySystemFill))
            .overlay { Image(systemName: "person.fill").foregroundStyle(.secondary) }
    }
}
