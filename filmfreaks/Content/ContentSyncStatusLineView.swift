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

    private var presentation: ContentSyncStatusPresentation {
        ContentSyncStatusPresentation.make(
            isConnected: isConnected,
            isSyncing: isSyncing,
            pendingChangesCount: pendingChangesCount,
            lastError: lastError
        )
    }

    var body: some View {
        if presentation.shouldShow {
            HStack(spacing: 6) {
                Image(systemName: presentation.iconName)
                Text(presentation.labelText)
                    .lineLimit(2)
                Spacer(minLength: 0)
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .padding(.horizontal)
            .padding(.bottom, 6)
            .accessibilityLabel(presentation.labelText)
        }
    }
}
