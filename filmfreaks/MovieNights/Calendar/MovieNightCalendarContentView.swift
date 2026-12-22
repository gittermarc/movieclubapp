//
//  MovieNightCalendarContentView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 15.04.26.
//

import Foundation
internal import SwiftUI

/// Embeddable calendar content for Movie Nights.
///
/// Kept separate from the standalone screen wrapper so the planning hub can
/// host the existing calendar behavior without taking over calendar-specific
/// state, sheets or actions.
struct MovieNightCalendarContentView: View {
    @MovieNightTheme private var theme
    @EnvironmentObject private var movieStore: MovieStore
    @EnvironmentObject private var movieNightStore: MovieNightStore
    @EnvironmentObject private var userStore: UserStore
    @EnvironmentObject private var groupStore: CloudKitGroupStore
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.movieNightRatingAction) private var movieNightRatingAction
    @Environment(\.movieNightFilmPollLinkAction) private var filmPollLinkAction
    @Environment(\.appRatingHandoff) private var ratingHandoff

    @State private var monthAnchor: Date
    @State private var selectedDay: Date
    @State private var snapshot = MovieNightCalendarSnapshot()
    @State private var snapshotInput: MovieNightCalendarSnapshotInput?
    #if DEBUG && targetEnvironment(simulator)
    @Environment(\.nightThemeCalendarTrace) private var nightThemeCalendarTrace
    #endif

    @State private var proposal: ProposalPresentation?
    @State private var selectedEvent: SelectedEvent? = nil
    @State private var personalCalendarOwnsDetail = false
    @State private var pendingPersonalCalendarHandoff: (token: UUID, coordinator: AppRatingHandoffCoordinator)?
    @State private var pendingRating: MovieNightRatingRoute?
    @State private var pendingFilmPollLink: MovieNightFilmPollLinkRoute?

    init(initialDate: Date = .now) {
        _monthAnchor = State(initialValue: Calendar.current.startOfMonth(for: initialDate))
        _selectedDay = State(initialValue: Calendar.current.startOfDay(for: initialDate))
    }

    private var m: DisplaySettings.LayoutMetrics { displaySettings.metrics }

    private var groupId: String {
        (movieStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var groupName: String {
        let raw = (movieStore.currentGroupName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "Gruppe" : raw
    }

    private var monthTitle: String {
        Self.monthTitleFormatter.string(from: monthAnchor)
    }

    private var requiresGroupContext: Bool {
        UUID(uuidString: groupId) != nil
    }

    private var isGroupContextReady: Bool {
        guard !groupId.isEmpty else { return false }
        if !requiresGroupContext { return true }
        return GroupContextStore.context(forGroupId: groupId) != nil
    }

    private var defaultProposedStart: Date {
        Calendar.current.defaultMovieNightStart(for: selectedDay)
    }

    private var calendarInput: MovieNightCalendarSnapshotInput {
        MovieNightCalendarSnapshotInput(context: movieStore.ratingWriteContext,
            monthAnchor: monthAnchor, selectedDay: selectedDay)
    }

    private var currentSnapshot: MovieNightCalendarSnapshot {
        snapshotInput == calendarInput ? snapshot : MovieNightCalendarSnapshot()
    }

    private func updateSnapshot() {
        #if DEBUG && targetEnvironment(simulator)
        nightThemeCalendarTrace?.recordUpdate()
        #endif
        snapshotInput = calendarInput
        snapshot = MovieNightCalendarSnapshotBuilder.build(
            events: movieNightStore.events(for: groupId),
            monthAnchor: monthAnchor,
            selectedDay: selectedDay
        )
    }

    var body: some View {
        let context = movieStore.ratingWriteContext
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                headerCard

                MovieNightCalendarMonthView(
                    monthAnchor: monthAnchor,
                    selectedDay: $selectedDay,
                    events: currentSnapshot.eventsInMonth
                )

                DayEventListView(
                    day: selectedDay,
                    groupId: groupId,
                    events: currentSnapshot.eventsForSelectedDay,
                    memberIDs: userStore.currentGroupId == groupId ? Set(userStore.users.map(\.id)) : [],
                    onSelectEvent: { event in
                        guard movieStore.ratingWriteContext == context,
                              currentSnapshot.eventsForSelectedDay.contains(where: { $0.id == event.id }) else { return }
                        selectedEvent = SelectedEvent(id: event.id, groupId: groupId, context: context)
                    }
                )
            }
            .appSectionReadableWidth()
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
        }
        .movieNightPage(displaySettings)
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityIdentifier("movieNight.calendar.scroll")
        .task(id: context) {
            guard movieStore.ratingWriteContext == context else { return }
            let requestedGroupId = (context.groupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            updateSnapshot()
            await movieNightStore.refreshFromCloud(groupId: requestedGroupId, force: false)
        }
        .onAppear {
            updateSnapshot()
        }
        .onChange(of: movieNightStore.eventsByGroup) { _, _ in
            updateSnapshot()
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            proposal = nil
            if !personalCalendarOwnsDetail { selectedEvent = nil }
            pendingRating = nil
            pendingFilmPollLink = nil
            updateSnapshot()
        }
        .onChange(of: monthAnchor) { _, newValue in
            let cal = Calendar.current
            if !cal.isDate(selectedDay, equalTo: newValue, toGranularity: .month) {
                selectedDay = cal.startOfDay(for: cal.startOfMonth(for: newValue))
            }
            updateSnapshot()
        }
        .onChange(of: selectedDay) { _, _ in
            updateSnapshot()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    guard movieStore.ratingWriteContext == context else { return }
                    proposal = ProposalPresentation(groupId: groupId, context: context, initialDate: defaultProposedStart)
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Filmabend vorschlagen")
                .accessibilityIdentifier("movieNight.calendar.propose")
                .disabled(userStore.selectedUser == nil || !isGroupContextReady)
            }
        }
        .sheet(item: $proposal) { presentation in
          if movieStore.ratingWriteContext == presentation.context {
            ProposeMovieNightSheet(
                groupId: presentation.groupId,
                initialDate: presentation.initialDate,
                context: presentation.context
            )
                .environmentObject(movieNightStore)
                .environmentObject(userStore)
                .environmentObject(displaySettings)
          }
        }
        .sheet(item: $selectedEvent, onDismiss: detailDidDismiss) { selection in
          if movieStore.ratingWriteContext == selection.context || personalCalendarOwnsDetail {
            MovieNightDetailSheet(groupId: selection.groupId, eventId: selection.id, context: selection.context,
                onRatingRequest: { route in
                    guard route.isCurrent, route.request.writeContext == selection.context,
                          selectedEvent?.id == selection.id else { return }
                    pendingRating = route
                    selectedEvent = nil
                }, onPersonalCalendarOwnershipChange: { ownsPresentation in
                    personalCalendarOwnsDetail = ownsPresentation
                    if !ownsPresentation, movieStore.ratingWriteContext != selection.context {
                        selectedEvent = nil
                    }
                }, onPersonalCalendarHandoff: { token, coordinator in
                    pendingPersonalCalendarHandoff = (token, coordinator)
                    selectedEvent = nil
                })
                .environmentObject(movieNightStore)
                .environmentObject(userStore)
                .environmentObject(displaySettings)
                .environment(\.movieNightFilmPollLinkAction, MovieNightFilmPollLinkAction { route in
                    let open: @MainActor @Sendable () -> Void = {
                        guard route.isCurrent, route.context == selection.context,
                              selectedEvent?.id == selection.id else { return }
                        pendingFilmPollLink = route
                        selectedEvent = nil
                    }
                    if let ratingHandoff { ratingHandoff.request(open, admission: { route.isCurrent }) }
                    else { open() }
                })
          }
        }
    }

    private func detailDidDismiss() {
        let calendarHandoff = pendingPersonalCalendarHandoff
        pendingPersonalCalendarHandoff = nil
        let filmRoute = pendingFilmPollLink
        pendingFilmPollLink = nil
        let route = pendingRating
        pendingRating = nil
        if let calendarHandoff {
            calendarHandoff.coordinator.didDismiss(id: calendarHandoff.token)
            return
        }
        if let filmRoute { filmPollLinkAction(filmRoute); return }
        guard let route else { return }
        movieNightRatingAction(route)
    }

    private var headerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            MovieNightCalendarMonthControls(title: monthTitle,
                onPrevious: { changeMonth(by: -1) }, onNext: { changeMonth(by: 1) })

            MovieNightAdaptiveRow(primaryMinimum: 70, spacing: m.rowHStackSpacing,
                forceVertical: dynamicTypeSize.isAccessibilitySize) {
                todayButton
                statusPill
            }

            Text(groupName)
                .font(.caption)
                .foregroundStyle(theme.metadata)
                .fixedSize(horizontal: false, vertical: true)

            if !movieNightStore.isLoaded {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Kalenderdaten werden geladen …")
                        .font(.subheadline)
                        .foregroundStyle(theme.metadata)
                }
                .padding(.top, 4)
            } else if requiresGroupContext && !isGroupContextReady {
                VStack(alignment: .leading, spacing: m.cardInnerSpacing) {
                    Image(systemName: "icloud.and.arrow.down")
                        .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
                        .foregroundStyle(theme.metadata)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Gruppe wird noch geladen …")
                            .font(.subheadline.weight(.semibold))
                        Text("Kurz warten – oder neu laden.")
                            .font(.caption)
                            .foregroundStyle(theme.metadata)
                    }

                    Button("Neu laden") {
                        let requestedContext = movieStore.ratingWriteContext
                        let requestedGroupId = groupId
                        Task {
                            await groupStore.refresh()
                            guard movieStore.ratingWriteContext == requestedContext,
                                  !Task.isCancelled else { return }
                            await movieNightStore.refreshFromCloud(groupId: requestedGroupId, force: true)
                            guard movieStore.ratingWriteContext == requestedContext,
                                  !Task.isCancelled else { return }
                            movieNightStore.flushPendingCloudChanges()
                        }
                    }
                    .appearanceSecondaryAction(displaySettings)
                    .controlSize(.small)
                }
                .padding(.top, 6)
            } else if currentSnapshot.eventsInMonth.isEmpty {
                Text("In diesem Monat sind noch keine Filmabende geplant.")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .padding(.top, 2)
            } else {
                Text("Tippe auf einen Eintrag, um zuzusagen oder abzusagen.")
                    .font(.caption)
                    .foregroundStyle(theme.metadata)
                    .padding(.top, 2)
            }
        }
        .padding(m.cardPadding)
        .movieNightCardSurface()
    }

    private func changeMonth(by value: Int) {
        monthAnchor = Calendar.current.date(byAdding: .month, value: value, to: monthAnchor) ?? monthAnchor
    }

    private var todayButton: some View {
        Button {
            selectedDay = Calendar.current.startOfDay(for: .now)
            monthAnchor = Calendar.current.startOfMonth(for: .now)
        } label: {
            Text("Heute").frame(minHeight: 44)
        }
        .disabled(Calendar.current.isDate(selectedDay, inSameDayAs: .now)
            && Calendar.current.isDate(monthAnchor, equalTo: .now, toGranularity: .month))
        .accessibilityIdentifier("movieNight.calendar.today")
    }

    private var statusPill: some View {
        let upcoming = movieNightStore.upcomingEvents(for: groupId).count
        return HStack(spacing: 6) {
            Image(systemName: "calendar")
                .symbolRenderingMode(theme.palette == nil ? .hierarchical : .monochrome)
            Text(upcoming == 1 ? "1 geplant" : "\(upcoming) geplant")
                .font(.caption.weight(.semibold))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .foregroundStyle(theme.metadata)
        .movieNightInsetSurface()
    }

    private static let monthTitleFormatter: DateFormatter = {
        let df = DateFormatter()
        df.locale = .current
        df.setLocalizedDateFormatFromTemplate("MMMM yyyy")
        return df
    }()

    private struct SelectedEvent: Identifiable {
        let id: UUID
        let groupId: String
        let context: MovieRatingWriteContext
    }

    private struct ProposalPresentation: Identifiable {
        let id = UUID()
        let groupId: String
        let context: MovieRatingWriteContext
        let initialDate: Date
    }
}

private extension Calendar {
    func startOfMonth(for date: Date) -> Date {
        let comps = dateComponents([.year, .month], from: date)
        return self.date(from: comps) ?? date
    }

    func defaultMovieNightStart(for day: Date) -> Date {
        let base = startOfDay(for: day)
        if let candidate = date(bySettingHour: 20, minute: 0, second: 0, of: base) {
            return candidate
        }
        return day
    }
}

private nonisolated struct MovieNightCalendarSnapshotInput: Equatable {
    let context: MovieRatingWriteContext
    let monthAnchor: Date
    let selectedDay: Date
}
