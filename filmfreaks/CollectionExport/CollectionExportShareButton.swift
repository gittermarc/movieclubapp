import Foundation
internal import SwiftUI

struct CollectionExportShareButton: View {
    private let opening: CollectionExportOpening
    private let generation: UUID
    @ObservedObject private var share: CollectionExportShareSession
    @State private var source = CollectionExportShareSourceRef()
    @Environment(\.collectionExportShareRoute) private var route
    @Environment(\.collectionExportSharePresenter) private var presenter
    @Environment(\.appRatingHandoff) private var handoff

    init(opening: CollectionExportOpening, generation: UUID) {
        self.opening = opening
        self.generation = generation
        self.share = opening.share
    }

    var body: some View {
        if let route, let handoff, let presenter {
            CollectionExportAction(title: "Sichern oder teilen", id: "export.share", emphasized: true) {
                guard !share.busy, opening.generation == generation else { return }
                let anchor = CollectionExportShareAnchor.capture(
                    source.view, route: route, opening: opening, handoff: handoff
                )
                share.start(opening: opening, generation: generation, anchor: anchor,
                            handoff: handoff, presenter: presenter)
            }
            .background(CollectionExportShareBackground(source: source).accessibilityHidden(true))
            .accessibilityHint("Öffnet die Freigabe für diese geprüfte Datei.")
            .disabled(share.busy)
        }
    }
}
