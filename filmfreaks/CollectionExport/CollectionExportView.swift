import Foundation
internal import SwiftUI
internal import UIKit

struct CollectionExportView: View {
    @ObservedObject var opening: CollectionExportOpening
    @EnvironmentObject private var display: DisplaySettings
    @Environment(\.collectionExportSharePresenter) private var presenter
    @MovieDetailAccessibility private var accessibility
    @AccessibilityFocusState private var statusFocused: Bool
    @State private var unsuccessfulCheck: UUID?
    @StateObject private var savePanel = CollectionExportSavePanel()

    var body: some View {
        let state = opening.state
        let token = opening.generation
        ScrollView {
            VStack(alignment: .leading, spacing: display.metrics.rowHStackSpacing + 4) {
                if let group = opening.localGroupName {
                    Text(verbatim: group)
                        .font(.title2.bold())
                        .accessibilityAddTraits(.isHeader)
                        .collectionExportRole("export.group")
                }
                if let message = state.message {
                    Text(verbatim: unsuccessfulCheck == token ? "Die Sammlung ist weiterhin nicht verfügbar. Prüfe unter „Mehr“ die Gruppe und dein Profil." : message)
                        .font(.headline)
                        .accessibilityFocused($statusFocused)
                        .collectionExportRole("export.status")
                        .onAppear { statusFocused = true }
                }
                content(state, token: token)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 700, alignment: .leading)
            .padding(display.metrics.rowHStackSpacing)
            .collectionExportFootprint("page")
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("export.scroll")
        .id(state.page)
        .background(Color(uiColor: .systemGroupedBackground))
        .fontDesign(display.preferredFontDesign)
        .tint(display.tintColor)
        .transaction { transaction in
            if accessibility.reduceMotion { transaction.disablesAnimations = true }
        }
        .modifier(CollectionExportSaveHost(panel: savePanel, format: opening.format.fileFormat))
    }

    @ViewBuilder
    private func content(_ state: CollectionExportState, token: UUID) -> some View {
        switch state {
        case .unavailable:
            CollectionExportAction(title: "Zugriff erneut prüfen", id: "export.reset") { [weak opening] in
                guard let opening, opening.generation == token else { return }
                opening.reset(generation: token)
                if opening.state == .unavailable {
                    unsuccessfulCheck = token
                    statusFocused = true
                }
            }
        case .working:
            if !accessibility.reduceMotion {
                ProgressView().accessibilityHidden(true)
            }
            CollectionExportAction(title: "Abbrechen", id: "export.cancel") { [weak opening] in
                opening?.cancel(generation: token)
            }
        case .ready(let preview):
            CollectionExportReviewView(preview: preview) { [weak opening] in
                opening?.discard(generation: token)
            }
            .disabled(opening.share.busy)
            if presenter != nil {
                CollectionExportDisclosure(preview: preview)
                CollectionExportShareButton(opening: opening, generation: token, savePanel: savePanel)
                if let result = opening.share.outcome {
                    CollectionExportShareStatus(outcome: result)
                } else if opening.share.closedWithoutResult {
                    Text("Freigabe geschlossen. Prüfe im gewählten Ziel, ob die Datei angekommen ist.")
                        .collectionExportRole("export.share.closed")
                }
            }
        case .initial, .empty, .cancelled, .failed:
            if let form = opening.form {
                if opening.share.outcome == .finished {
                    CollectionExportShareStatus(outcome: .finished)
                }
                if state.offersRetry {
                    CollectionExportAction(title: "Erneut versuchen", id: "export.retry") { [weak opening] in
                        opening?.prepare(generation: token)
                    }
                    .disabled(!form.canPrepare)
                }
                Text("Du prüfst die Datei auf diesem Gerät. Sie enthält den lokalen Stand, auch noch nicht synchronisierte Änderungen. Beiträge von anderen Geräten können fehlen. Entwürfe bleiben privat.")
                    .font(.callout)
                CollectionExportSelectionView(form: form, choose: { [weak opening] action in
                    opening?.choose(action, generation: token)
                }, prepare: { [weak opening] in
                    opening?.prepare(generation: token)
                })
            }
        }
    }
}

private nonisolated extension CollectionExportState {
    enum Page: Hashable { case form, progress, status, review, access }

    var page: Page {
        switch self {
        case .initial: return .form
        case .working: return .progress
        case .empty, .cancelled, .failed: return .status
        case .ready: return .review
        case .unavailable: return .access
        }
    }

    var offersRetry: Bool {
        switch self {
        case .cancelled, .failed: return true
        default: return false
        }
    }
}
