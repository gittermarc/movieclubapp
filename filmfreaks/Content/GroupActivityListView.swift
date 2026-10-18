//
//  GroupActivityListView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 06.02.26.
//

internal import SwiftUI

struct GroupActivityListView: View {

    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var displaySettings: DisplaySettings

    @State private var selectedMovieNight: MovieNightSheetSelection? = nil
    @State private var selectedMovieNightContext: MovieRatingWriteContext?

    private var movieNightSelection: Binding<MovieNightSheetSelection?> {
        let context = movieStore.ratingWriteContext
        let selectedGroupId = groupId
        return Binding(
            get: { selectedMovieNight },
            set: { selection in
                guard movieStore.ratingWriteContext == context else { return }
                guard selection == nil || selection?.groupId == selectedGroupId else { return }
                selectedMovieNightContext = selection == nil ? nil : context
                selectedMovieNight = selection
            }
        )
    }

    private var groupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var movieEvents: [GroupActivityEvent] {
        movieStore.activityEvents(displayMode: displaySettings.ratingDisplayMode)
    }

    private var nightEvents: [MovieNightActivityEvent] {
        movieNightStore.activityEvents(for: groupId)
    }

    private var unifiedEvents: [UnifiedGroupActivityEvent] {
        let movies = movieEvents.map { UnifiedGroupActivityEvent(movieEvent: $0) }
        let nights = nightEvents.map { UnifiedGroupActivityEvent(movieNightActivity: $0) }
        return (movies + nights).sorted(by: { $0.date > $1.date })
    }

    var body: some View {
        Group {
            if unifiedEvents.isEmpty {
                ContentUnavailableView(
                    "Keine Aktivität",
                    systemImage: "sparkles",
                    description: Text("Wenn in der Gruppe was passiert, siehst du es hier.")
                )
            } else {
                List {
                    ForEach(unifiedEvents) { event in
                        UnifiedGroupActivityRowView(event: event, movieNightSelection: movieNightSelection)
                            .padding(.vertical, 4)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Aktivität")
        .onAppear {
            GroupActivitySessionStateStore.markViewed(
                groupId: groupId,
                userId: userStore.selectedUser?.id,
                userName: userStore.selectedUser?.name
            )
        }
        .sheet(item: $selectedMovieNight) { selection in
          if let context = selectedMovieNightContext, movieStore.ratingWriteContext == context {
            MovieNightDetailSheet(groupId: selection.groupId, eventId: selection.id, context: context)
                .environmentObject(movieNightStore)
                .environmentObject(userStore)
                .environmentObject(displaySettings)
          }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            selectedMovieNight = nil
            selectedMovieNightContext = nil
        }
        .onChange(of: userStore.selectedUser?.id) { _, _ in
            GroupActivitySessionStateStore.markViewed(
                groupId: groupId,
                userId: userStore.selectedUser?.id,
                userName: userStore.selectedUser?.name
            )
        }
    }
}
