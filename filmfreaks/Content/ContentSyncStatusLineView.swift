//
//  ContentSyncStatusLineView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Subtile Sync-Status-Zeile, die nur erscheint, wenn es wirklich etwas zu zeigen gibt.
///
/// Ziel: ContentView schlank halten und Sync-/Netzwerk-Status konsistent darstellen.
struct ContentSyncStatusLineView: View {

    let isConnected: Bool
    let isSyncing: Bool
    let pendingChangesCount: Int
    let lastError: String?
    var surfacePalette: AppearancePalette? = nil

    private var presentation: ContentSyncStatusPresentation {
        ContentSyncStatusPresentation.make(
            isConnected: isConnected,
            isSyncing: isSyncing,
            pendingChangesCount: pendingChangesCount,
            lastError: lastError
        )
    }

    private var errorMessage: String? {
        guard let message = lastError?.trimmingCharacters(in: .whitespacesAndNewlines),
              !message.isEmpty else { return nil }
        return message
    }

    var body: some View {
        if presentation.shouldShow {
            VStack(alignment: .leading, spacing: 2) {
                Label(presentation.labelText, systemImage: presentation.iconName)
                    .accessibilityIdentifier("content.sync.status")

                if (!isConnected || isSyncing) && pendingChangesCount > 0 {
                    Text(pendingChangesCount == 1 ? "1 Änderung ausstehend" : "\(pendingChangesCount) Änderungen ausstehend")
                        .accessibilityIdentifier("content.sync.pending")
                }

                if let errorMessage {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        if surfacePalette != nil {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                                .accessibilityHidden(true)
                        }
                        Text(errorMessage)
                            .foregroundStyle(surfacePalette?.text ?? .red)
                            .accessibilityIdentifier("content.sync.error")
                    }
                }
            }
            .font(.caption)
            .foregroundStyle(surfacePalette.map { AnyShapeStyle($0.metadata) } ?? AnyShapeStyle(.secondary))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.bottom, 4)
        }
    }
}
