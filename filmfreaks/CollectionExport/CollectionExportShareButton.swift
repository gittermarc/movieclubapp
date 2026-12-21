import Foundation
internal import SwiftUI

struct CollectionExportShareButton: View {
    private let opening: CollectionExportOpening
    private let generation: UUID
    private let savePanel: CollectionExportSavePanel
    @ObservedObject private var share: CollectionExportShareSession
    @State private var source = CollectionExportShareSourceRef()
    @State private var saveSource = CollectionExportShareSourceRef()
    @Environment(\.collectionExportShareRoute) private var route
    @Environment(\.collectionExportSharePresenter) private var presenter
    @Environment(\.appRatingHandoff) private var handoff

    init(opening: CollectionExportOpening, generation: UUID, savePanel: CollectionExportSavePanel) {
        self.opening = opening
        self.generation = generation
        self.share = opening.share
        self.savePanel = savePanel
    }

    var body: some View {
        if let route, let handoff, let presenter {
            CollectionExportAction(title: "In Dateien sichern", id: "export.save", emphasized: true) {
                CollectionExportShareTrace.saveRequested.record()
                start(saveSource, route: route, handoff: handoff, presenter: presenter.forSaving(in: savePanel))
            }
            .background(CollectionExportShareBackground(source: saveSource).accessibilityHidden(true))
            .accessibilityHint("Öffnet die Ordnerauswahl für diese geprüfte Datei.")
            .disabled(share.busy)
            CollectionExportAction(title: "Teilen", id: "export.share") {
                CollectionExportShareTrace.shareRequested.record()
                start(source, route: route, handoff: handoff, presenter: presenter)
            }
            .background(CollectionExportShareBackground(source: source).accessibilityHidden(true))
            .accessibilityHint("Öffnet die Freigabe für diese geprüfte Datei.")
            .disabled(share.busy)
        }
    }

    private func start(_ ref: CollectionExportShareSourceRef, route: CollectionExportShareRoute,
                       handoff: AppRatingHandoffCoordinator, presenter: CollectionExportSharePresenter) {
        guard !share.busy, opening.generation == generation else { return }
        let anchor = CollectionExportShareAnchor.capture(
            ref.view, route: route, opening: opening, handoff: handoff
        )
        share.start(opening: opening, generation: generation, anchor: anchor,
                    handoff: handoff, presenter: presenter)
    }
}
