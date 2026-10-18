internal import SwiftUI

struct SearchResultDetailAddToListSectionView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let isInWatched: Bool
    let isInBacklog: Bool
    let isContextCurrent: Bool
    let makeMovie: () -> Movie
    let onAddToWatched: (Movie) -> MovieStoreAddResult?
    let onAddToBacklog: (Movie) -> MovieStoreAddResult?
    let onDone: () -> Void

    var body: some View {
        SearchResultDetailSectionCard(title: "Deine Sammlung") {
            if let statusDescription {
                Label(statusDescription, systemImage: "checkmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("search.detail.membership")
            }

            if dynamicTypeSize.isAccessibilitySize {
                verticalActions
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) {
                        watchedButton
                        backlogButton
                    }
                    .fixedSize(horizontal: true, vertical: false)
                    verticalActions
                }
            }
        }
    }

    private var verticalActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            watchedButton
            backlogButton
        }
    }

    private var watchedButton: some View {
        Button {
            if onAddToWatched(makeMovie()) != nil { onDone() }
        } label: {
            Label(isInWatched ? "Schon in Gesehen" : "Zu Gesehen hinzufügen", systemImage: "checkmark.circle")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .disabled(isInWatched || !isContextCurrent)
        .accessibilityIdentifier("search.detail.add.watched")
    }

    private var backlogButton: some View {
        Button {
            if onAddToBacklog(makeMovie()) != nil { onDone() }
        } label: {
            Label(isInBacklog ? "Schon im Backlog" : "Zum Backlog hinzufügen", systemImage: "text.badge.plus")
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .disabled(isInWatched || isInBacklog || !isContextCurrent)
        .accessibilityIdentifier("search.detail.add.backlog")
    }

    private var statusDescription: String? {
        if isInWatched && isInBacklog {
            return "Bereits in Gesehen und im Backlog."
        } else if isInWatched {
            return "Bereits in Gesehen."
        } else if isInBacklog {
            return "Bereits im Backlog."
        }
        return nil
    }
}
