//
//  MovieNightDetailSheet.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
internal import SwiftUI

/// P2: Detail sheet for a movie night proposal (local only).
struct MovieNightDetailSheet: View {

    let groupId: String
    let eventId: UUID
    let isEmbedded: Bool

    @EnvironmentObject var movieStore: MovieStore

    @EnvironmentObject var movieNightStore: MovieNightStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var groupStore: CloudKitGroupStore
    @EnvironmentObject var displaySettings: DisplaySettings
    @Environment(\.dismiss) var dismiss

    @State var showDeleteConfirm: Bool = false
    @State private var openingContext: MovieRatingWriteContext?

    init(
        groupId: String,
        eventId: UUID,
        isEmbedded: Bool = false,
        context: MovieRatingWriteContext? = nil
    ) {
        self.groupId = groupId
        self.eventId = eventId
        self.isEmbedded = isEmbedded
        self._openingContext = State(initialValue: context)
    }

    var isOpeningContextCurrent: Bool {
        guard let openingContext else { return false }
        return movieStore.ratingWriteContext == openingContext
            && (openingContext.groupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                == groupId.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var event: MovieNightEvent? {
        movieNightStore.events(for: groupId).first(where: { $0.id == eventId })
    }

    var requiresGroupContext: Bool {
        UUID(uuidString: groupId.trimmingCharacters(in: .whitespacesAndNewlines)) != nil
    }

    var isGroupContextReady: Bool {
        let gid = groupId.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !gid.isEmpty else { return false }
        if !requiresGroupContext { return true }
        return GroupContextStore.context(forGroupId: gid) != nil
    }

    var actionsDisabled: Bool {
        !isOpeningContextCurrent
            || (userStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                != groupId.trimmingCharacters(in: .whitespacesAndNewlines)
            || (requiresGroupContext && !isGroupContextReady)
    }

    var body: some View {
        Group {
            if isEmbedded {
                detailContent
            } else {
                NavigationStack { detailContent }
            }
        }
        .tint(displaySettings.tintColor)
        .onAppear {
            if openingContext == nil { openingContext = movieStore.ratingWriteContext }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            showDeleteConfirm = false
            if !isEmbedded { dismiss() }
        }
    }

    private var detailContent: some View {
            Group {
                if let event {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if requiresGroupContext && !isGroupContextReady {
                                contextNotReadyCard
                            }
                            headerCard(event: event)
                            myResponseCard(event: event)
                            participantsCard(event: event)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .background(Color(.systemGroupedBackground))
                } else {
                    ContentUnavailableView(
                        "Filmabend nicht gefunden",
                        systemImage: "exclamationmark.triangle",
                        description: Text("Der Vorschlag wurde möglicherweise gelöscht.")
                    )
                    .padding()
                }
            }
            .navigationTitle("Filmabend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !isEmbedded {
                        Button("Fertig") { dismiss() }
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        if let event {
                            Button(role: .destructive) {
                                showDeleteConfirm = true
                            } label: {
                                Label("Vorschlag löschen", systemImage: "trash")
                            }

                            Divider()

                            if event.status == .cancelled {
                                Button {
                                    setEventStatus(.open, event: event)
                                } label: {
                                    Label("Wieder öffnen", systemImage: "arrow.counterclockwise")
                                }
                            } else {
                                Button {
                                    setEventStatus(.cancelled, event: event)
                                } label: {
                                    Label("Absagen", systemImage: "xmark.circle")
                                }
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .disabled(actionsDisabled || event?.permitsProposalActions == false)
                }
            }
            .confirmationDialog(
                "Vorschlag löschen?",
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button("Löschen", role: .destructive) {
                    guard isOpeningContextCurrent else { return }
                    if let event {
                        deleteEventAndDismiss(event)
                    } else {
                        dismiss()
                    }
                }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Der Vorschlag wird aus der Gruppe entfernt.")
            }
    }
}

#Preview {
    MovieNightDetailSheet(groupId: "", eventId: UUID())
        .environmentObject(MovieStore.preview())
        .environmentObject(MovieNightStore.preview())
        .environmentObject(UserStore.preview())
        .environmentObject(CloudKitGroupStore())
        .environmentObject(DisplaySettings())
}
