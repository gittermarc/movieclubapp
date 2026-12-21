import CoreTransferable
import Foundation
internal import SwiftUI
import UniformTypeIdentifiers

/// The selected kind is already mounted before the tap. Keep that single
/// exporter in place through dismissal even when the preview is withdrawn.
struct CollectionExportSaveHost: ViewModifier {
    @ObservedObject var panel: CollectionExportSavePanel
    let format: CollectionExportFileFormat

    private var usesCSV: Bool {
        guard let request = panel.sheet else { return format == .csv }
        return request.item.typeIdentifier == UTType.commaSeparatedText.identifier
    }

    func body(content: Content) -> some View {
        content.background {
            if DataSafetyRuntime.allowsLiveServices {
                if usesCSV {
                    CollectionExportSaveTarget<CollectionExportSaveCSV>(panel: panel)
                } else {
                    CollectionExportSaveTarget<CollectionExportSaveJSON>(panel: panel)
                }
            }
        }
    }
}

private struct CollectionExportSaveTarget<Kind: CollectionExportSaveKind>: View {
    @ObservedObject var panel: CollectionExportSavePanel

    var body: some View {
        let request = panel.sheet
        let document = request.flatMap { CollectionExportSaveDocument<Kind>($0.item) }
        let presented = Binding(
            get: { document != nil && request?.isAttached == true && panel.showing },
            set: { if !$0 && document != nil { request?.bindingClosed() } }
        )
        Color.clear
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .fileExporter(
                isPresented: presented, item: document, contentTypes: [Kind.contentType],
                defaultFilename: document?.defaultName,
                onCompletion: { result in
                    guard document != nil else { return }
                    switch result {
                    case .success:
                        request?.complete(.finished)
                    case .failure(let error):
                        let cancelled = (error as? CocoaError)?.code == .userCancelled || error is CancellationError
                        request?.complete(cancelled ? .cancelled : .failed)
                    }
                },
                onCancellation: { if document != nil { request?.complete(.cancelled) } }
            )
    }
}
