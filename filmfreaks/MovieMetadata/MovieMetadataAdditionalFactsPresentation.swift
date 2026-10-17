import Foundation

/// Preserve richer TMDb facts, adding only supplemental values not already present.
nonisolated enum MovieMetadataAdditionalFactsPresentation {
    static func make(
        releaseDateText: String?,
        originalTitleText: String?,
        originalLanguageText: String?,
        factsPresentation: MovieFactsPresentation?
    ) -> MovieFactsPresentation? {
        var items = (factsPresentation?.items ?? []).filter { $0.id != "runtime" }
        append(releaseDateText, id: "releaseDate", title: "Veröffentlichung", image: "calendar", to: &items)
        append(originalTitleText, id: "originalTitle", title: "Originaltitel", image: "text.quote", to: &items)
        append(originalLanguageText, id: "originalLanguage", title: "Originalsprache", image: "globe", to: &items)
        guard !items.isEmpty else { return nil }
        return MovieFactsPresentation(items: items, certification: factsPresentation?.certification)
    }

    private static func append(_ text: String?, id: String, title: String, image: String, to items: inout [MovieFactItem]) {
        guard !items.contains(where: { $0.id == id }),
              let text = text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }
        items.append(MovieFactItem(id: id, title: title, value: text, systemImage: image))
    }
}
