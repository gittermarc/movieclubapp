//
//  MovieNightDetailSheet.swift
//  filmfreaks
//
//  Created by Marc Fechner on 13.02.26.
//

import Foundation
import Combine
internal import SwiftUI

/// Existing calendar sheet / embedded club destination over shared domain stores.
struct MovieNightDetailSheet: View {

    let groupId: String
    let eventId: UUID
    let isEmbedded: Bool
    let onRatingRequest: ((MovieNightRatingRoute) -> Void)?
    let onPersonalCalendarOwnershipChange: ((Bool) -> Void)?
    let onPersonalCalendarHandoff: ((UUID, AppRatingHandoffCoordinator) -> Void)?

    @EnvironmentObject var movieStore: MovieStore

    @EnvironmentObject var movieNightStore: MovieNightStore
    @EnvironmentObject var userStore: UserStore
    @EnvironmentObject var groupStore: CloudKitGroupStore
    @EnvironmentObject var displaySettings: DisplaySettings
    var paletteReader = AppearancePaletteReader()
    var theme: MovieNightColors {
        let surface = paletteReader.customPalette(for: displaySettings)?.shellSurface
        return MovieNightColors(palette: surface, highContrast: surface?.accessibility.increasedContrast == true)
    }
    @Environment(\.dismiss) var dismiss
    @Environment(\.movieNightCompletion) var completionCoordinator
    @Environment(\.movieNightPlanningAccess) var planningAccess
    @Environment(\.movieNightRatingAction) var movieNightRatingAction
    @Environment(\.movieNightPresentationDate) var presentationDate
    @Environment(\.calendar) var calendar
    @Environment(\.timeZone) var timeZone
    @Environment(\.locale) var dateLocale
    @Environment(\.appRatingHandoff) var ratingHandoff
    @Environment(\.appContextTransition) var contextTransition
    @Environment(\.movieNightCalendarServices) var calendarServices
    @Environment(\.movieNightReminderServices) var reminderServices

    @StateObject var personalCalendar = MovieNightCalendarPresentationModel()
    @StateObject var personalReminder = MovieNightReminderPresentationModel()
    @StateObject var personalReminders = MovieNightReminderProjectionModel()

    @State var showDeleteConfirm: Bool = false
    @State var openingContext: MovieRatingWriteContext?
    @State var completionForm: MovieNightCompletionFormModel?
    @State private var protectedCompletionID: UUID?
    @State var completionFeedback: String?
    @State var pendingCompletion: MovieNightCompletionIntent?
    @State var planningIdentity: MovieNightPresentationIdentity?
    @State var planningIsSaving = false
    @State var planningFeedback: String?
    @State var editForm: MovieNightEditFormModel?
    @State var schedulingForm: MovieNightSchedulingFormModel?
    @State var filmPollPresentation: MovieNightFilmPollPresentation?
    @State var filmPollProtected = false

    init(
        groupId: String,
        eventId: UUID,
        isEmbedded: Bool = false,
        context: MovieRatingWriteContext? = nil,
        onRatingRequest: ((MovieNightRatingRoute) -> Void)? = nil,
        onPersonalCalendarOwnershipChange: ((Bool) -> Void)? = nil,
        onPersonalCalendarHandoff: ((UUID, AppRatingHandoffCoordinator) -> Void)? = nil
    ) {
        self.groupId = groupId
        self.eventId = eventId
        self.isEmbedded = isEmbedded
        self.onRatingRequest = onRatingRequest
        self.onPersonalCalendarOwnershipChange = onPersonalCalendarOwnershipChange
        self.onPersonalCalendarHandoff = onPersonalCalendarHandoff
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
        detailContextBlocked || planningIdentity?.isCurrent != true
            || (pendingCompletion.map { $0.stage != .finished } ?? false)
    }

    var detailContextBlocked: Bool {
        !isOpeningContextCurrent || planningIsSaving || hasPersonalPresentation
            || event?.planningIssue != nil
            || (userStore.currentGroupId ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                != groupId.trimmingCharacters(in: .whitespacesAndNewlines)
            || (requiresGroupContext && !isGroupContextReady)
    }

    var hasPersonalPresentation: Bool { personalCalendar.isBusy || personalReminder.isBusy }

    private var protectedCompletion: MovieNightCompletionFormModel? {
        guard !isEmbedded, filmPollPresentation == nil, schedulingForm == nil, editForm == nil,
              let form = completionForm, protectedCompletionID == form.id else { return nil }
        return form
    }

    var body: some View {
        Group {
            if isEmbedded {
                detailContent
            } else {
                NavigationStack { detailContent }
            }
        }
        .tint(theme.palette?.accent ?? displaySettings.tintColor)
        .fontDesign(displaySettings.preferredFontDesign)
        .onAppear {
            if openingContext == nil { openingContext = movieStore.ratingWriteContext }
            if planningIdentity == nil {
                planningIdentity = MovieNightPresentationIdentity(movies: movieStore, users: userStore, nights: movieNightStore)
            }
            readCompletionPresentation()
            observePersonalCalendarHistory()
            observePersonalReminders()
        }
        .onChange(of: event) { _, _ in readCompletionPresentation() }
        .onReceive(completionCoordinator?.$outcomes.eraseToAnyPublisher()
            ?? Just([String: MovieNightCompletionOutcome]()).eraseToAnyPublisher()) { outcomes in
            readCompletionPresentation()
            if let completion = event?.completion,
               let result = outcomes[completion.storageKey], result.operationID == completion.completionID,
               result.isLocallyComplete { completionFeedback = result.message }
        }
        .onChange(of: movieStore.ratingWriteContext) { _, _ in
            showDeleteConfirm = false
            personalCalendar.invalidate()
            personalReminder.invalidate()
            observePersonalCalendarHistory()
            observePersonalReminders()
            if !isEmbedded && editForm == nil && schedulingForm == nil && filmPollPresentation == nil && !hasPersonalPresentation { dismiss() }
        }
        .onChange(of: userStore.selectedUser?.id) { _, _ in
            observePersonalCalendarHistory()
            observePersonalReminders()
        }
        .onChange(of: userStore.users.map(\.id)) { _, _ in
            observePersonalCalendarHistory()
            observePersonalReminders()
        }
        // The modal host owns the swipe decision, including for its inline form.
        // A pushed club destination must never take over an enclosing sheet.
        .interactiveDismissDisabled(hasPersonalPresentation || protectedCompletion != nil)
        .background {
            if let form = protectedCompletion {
                MovieNightDismissalGuard(blocked: true, onAttempt: form.requestDiscardConfirmation)
            }
        }
        .sheet(item: Binding(get: { personalCalendar.presentation },
                            set: { if $0 == nil { personalCalendar.requestDismissal() } }),
               onDismiss: { [token = personalCalendar.dismissalToken] in
                   if let token { personalCalendarDidDismiss(token: token) }
               }) { presentation in
            MovieNightCalendarEditorView(session: presentation.session,
                onMount: { personalCalendar.editorDidMount(token: presentation.id) })
                .interactiveDismissDisabled()
                .onAppear { personalCalendar.editorDidAppear(token: presentation.id) }
        }
        .sheet(item: Binding(get: { personalReminder.presentation },
                            set: { if $0 == nil { personalReminder.requestDismissal() } }),
               onDismiss: { [token = personalReminder.dismissalToken] in
                   if let token { personalReminderDidDismiss(token: token) }
               }) { presentation in
            MovieNightReminderEditorView(model: presentation.session,
                onMount: { personalReminder.editorDidMount(token: presentation.id) },
                onAppear: { personalReminder.editorDidAppear(token: presentation.id) })
                .interactiveDismissDisabled()
        }
    }

    private var detailContent: some View {
            Group {
                if let presentation = filmPollPresentation {
                    MovieNightFilmPollFlowView(nights: movieNightStore, movies: movieStore, users: userStore,
                        authority: presentation.authority, eventID: eventId, pollID: presentation.pollID,
                        makeAuthority: makeFilmPollAuthority,
                        onClose: { filmPollPresentation = nil; filmPollProtected = false },
                        onProtectionChange: { filmPollProtected = $0 })
                        .id(presentation.id)
                } else if let form = schedulingForm {
                    MovieNightSchedulingFormView(model: form,
                        onClose: { if schedulingForm?.id == form.id { schedulingForm = nil } },
                        onSuccess: { result in
                            guard schedulingForm?.id == form.id, form.isCurrent else { return }
                            planningFeedback = result.message
                            schedulingForm = nil
                            readCompletionPresentation()
                        })
                } else if let form = editForm {
                    MovieNightEditFormView(model: form,
                        onClose: { if editForm?.id == form.id { editForm = nil } },
                        onSuccess: { result in
                            guard editForm?.id == form.id, form.isCurrent else { return }
                            planningFeedback = result.message
                            editForm = nil
                            readCompletionPresentation()
                        })
                } else if let form = completionForm {
                    MovieNightCompletionFormView(model: form,
                        onProtectionChange: { blocked in
                            guard !isEmbedded, completionForm?.id == form.id else { return }
                            protectedCompletionID = blocked ? form.id : nil
                        },
                        onClose: {
                            guard completionForm?.id == form.id else { return }
                            completionForm = nil
                            readCompletionPresentation()
                        },
                        onSuccess: { result in
                            guard completionForm?.id == form.id, form.identity.isCurrent else { return }
                            completionFeedback = result.message
                            completionForm = nil
                            readCompletionPresentation()
                        })
                } else if let event {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if requiresGroupContext && !isGroupContextReady {
                                contextNotReadyCard
                            }
                            headerCard(event: event)
                            personalCalendarCard(event: event)
                            personalReminderCard(event: event)
                            editingEntry(event: event)
                            filmPollEntry(event: event)
                            completionCard(event: event)
                            if event.permitsProposalActions { myResponseCard(event: event) }
                            participantsCard(event: event)
                        }
                        .appSectionReadableWidth()
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                    }
                    .accessibilityIdentifier("movieNight.detail.scroll")
                } else {
                    ContentUnavailableView(
                        "Filmabend nicht gefunden",
                        systemImage: "exclamationmark.triangle",
                        description: Text("Der Vorschlag wurde möglicherweise gelöscht.")
                    )
                    .padding()
                }
            }
            .movieNightPage(displaySettings)
            .navigationTitle(filmPollPresentation != nil ? "Filmabstimmung" : schedulingForm?.title ?? (editForm == nil ? "Filmabend" : "Filmabend bearbeiten"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !isEmbedded && completionForm == nil && editForm == nil && schedulingForm == nil && filmPollPresentation == nil {
                        Button("Fertig") { dismiss() }.disabled(hasPersonalPresentation)
                    }
                }

                ToolbarItem(placement: .primaryAction) {
                    if completionForm == nil, editForm == nil, schedulingForm == nil, filmPollPresentation == nil, let event, event.permitsProposalActions,
                       userStore.selectedUser?.id == event.proposerUserId {
                      Menu {
                            schedulingMenu(event: event)
                            Button(role: .destructive) {
                                showDeleteConfirm = true
                            } label: {
                                Label("Vorschlag löschen", systemImage: "trash")
                            }
                            .disabled(event.schedulingIssue != nil)

                            Divider()

                            if event.status == .cancelled {
                                Button {
                                    setEventStatus(.open, event: event)
                                } label: {
                                    Label("Wieder öffnen", systemImage: "arrow.counterclockwise")
                                }
                                .disabled(event.schedulingIssue != nil)
                            } else {
                                Button {
                                    setEventStatus(.cancelled, event: event)
                                } label: {
                                    Label("Absagen", systemImage: "xmark.circle")
                                }
                                .disabled(event.schedulingIssue != nil)
                            }
                      } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                      .disabled(actionsDisabled)
                      .accessibilityIdentifier("movieNight.actions")
                    }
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
