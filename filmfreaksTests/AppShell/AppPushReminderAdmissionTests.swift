import Foundation
import Testing
@testable import filmfreaks

/// The injected authority stands in for the personal opening lease. These
/// tests exercise the real coordinator, exclusive inbox and rating registry.
@MainActor
struct AppPushReminderAdmissionTests {
    @Test func identityRejectionBeforeResolutionCompletesWithoutGlobalRefreshPause() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let inbox = AppPushInbox(), window = UUID(), completed = TestEventCounter()
        let request = try probe.request(in: inbox)
        #expect(inbox.claim(windowID: window, isReady: true) == request)
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: probe.services, currentContext: { probe.context },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                inbox.complete(requestID: request.id, windowID: window)
                completed.increment()
            }, admission: { _ in "Bitte wähle das passende Profil." })
        try await completed.wait()
        #expect(probe.resolutions == 0 && probe.activations == 0 && probe.refreshes == 0)
        #expect(probe.failures == 0 && probe.completedContext == nil)
        #expect(!inbox.deliveryPaused && inbox.pendingCount == 0)
        let next = try #require(inbox.enqueue(groupID: "following"))
        #expect(inbox.claim(windowID: window, isReady: true) == next)
    }

    @Test func profileRoundTripDuringResolutionCannotAcquireActivationRights() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let gate = SnapshotBuildTestGate(), completed = TestEventCounter()
        let originalProfileEpoch = probe.profileEpoch
        let request = try probe.request(in: AppPushInbox())
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in
                await gate.wait()
                return probe.group
            }, refresh: { _ in probe.refreshes += 1 }, onFailure: { _ in
                probe.failures += 1
                return true
            }), currentContext: { probe.context },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            }, admission: { _ in
                probe.profileEpoch == originalProfileEpoch ? nil : "Die Profilauswahl wurde geändert."
            })
        try await dataSafetyEventually("Reminder did not reach group resolution") { gate.isHolding }
        let originalID = probe.profileID
        probe.selectProfile(UUID())
        probe.selectProfile(originalID)
        gate.release()
        try await completed.wait()
        #expect(probe.activations == 0 && probe.refreshes == 0 && probe.failures == 0)
        #expect(probe.completedContext == nil && probe.message != nil)
    }

    @Test func savedTargetProfileChangeDuringHeldCheckpointIsRecheckedBeforeActivation() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let protected = TestEventCounter(), completed = TestEventCounter()
        var held: (@MainActor () -> Void)?
        var savedTargetMatches = true
        let request = try probe.request(in: AppPushInbox())
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: probe.services, currentContext: { probe.context },
            protect: { operation in held = operation; protected.increment() },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            }, admission: { _ in savedTargetMatches ? nil : "Wähle das Erinnerungsprofil in der Zielgruppe." })
        try await protected.wait()
        savedTargetMatches = false
        held?()
        try await completed.wait()
        #expect(probe.activations == 0 && probe.refreshes == 0 && probe.failures == 0)
        #expect(probe.completedContext == nil)
    }

    @Test func removedRecipientWinsOverARefreshFailureAndNeverEntersRetryPolicy() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let gate = SnapshotBuildTestGate(), completed = TestEventCounter()
        var isCurrentMember = true
        let request = try probe.request(in: AppPushInbox())
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in probe.group }, refresh: { _ in
                probe.refreshes += 1
                await gate.wait()
                throw AppPushNavigationError.temporarilyUnavailable
            }, onFailure: { _ in probe.failures += 1; return true }),
            currentContext: { probe.context },
            activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            }, admission: { _ in isCurrentMember ? nil : "Dieses Profil gehört nicht mehr zur Gruppe." })
        try await dataSafetyEventually("Reminder refresh was not held") { gate.isHolding }
        isCurrentMember = false
        gate.release()
        try await completed.wait()
        #expect(probe.refreshes == 1 && probe.failures == 0)
        #expect(probe.completedContext == nil && probe.message == "Dieses Profil gehört nicht mehr zur Gruppe.")
    }

    @Test func sourceGenerationIsRecheckedAfterTheFinalActualSheetEnd() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let secondProtection = TestEventCounter(), completed = TestEventCounter()
        var held: (@MainActor () -> Void)?
        var sourceGeneration = 1
        let originalGeneration = sourceGeneration
        let request = try probe.request(in: AppPushInbox())
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: probe.services, currentContext: { probe.context },
            protect: { operation in
                probe.protections += 1
                if probe.protections == 1 { operation() }
                else { held = operation; secondProtection.increment() }
            }, activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completed.increment()
            }, admission: { _ in
                sourceGeneration == originalGeneration ? nil : "Diese Erinnerung ist überholt."
            })
        try await secondProtection.wait()
        sourceGeneration += 1
        held?()
        try await completed.wait()
        #expect(probe.activations == 1 && probe.refreshes == 1 && probe.failures == 0)
        #expect(probe.completedContext == nil && probe.message == "Diese Erinnerung ist überholt.")
    }

    @Test func failedRefreshChecksIdentityWithoutDemandingASuccessfulTargetRead() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let failed = TestEventCounter()
        let request = try probe.request(in: AppPushInbox())
        var stages: [AppPushNavigationStage] = []
        var completions = 0
        defer { coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in probe.group }, refresh: { _ in
                throw AppPushNavigationError.temporarilyUnavailable
            }, onFailure: { _ in
                probe.failures += 1
                failed.increment()
                return true
            }), currentContext: { probe.context },
            activate: { _ in probe.context }, complete: { _, _ in completions += 1 },
            admission: { stage in
                stages.append(stage)
                return stage == .afterRefresh ? "A successful authoritative source is required." : nil
            })
        try await failed.wait()
        #expect(stages.contains(.refreshFailed))
        #expect(!stages.contains(.afterRefresh))
        #expect(probe.failures == 1 && completions == 0)
    }

    @Test func editorOpenedInAnotherWindowDuringRefreshRequiresRetryAndRealDismiss() async throws {
        let probe = ReminderNavigationProbe(), coordinator = AppPushNavigationCoordinator()
        let inbox = AppPushInbox(), claimant = UUID(), otherWindow = UUID()
        let editor = AppRatingHandoffCoordinator(), session = UUID()
        let gate = SnapshotBuildTestGate(), dismiss = TestEventCounter(), completed = TestEventCounter()
        let request = try probe.request(in: inbox)
        #expect(inbox.claim(windowID: claimant, isReady: true) == request)
        inbox.handoffs.register(windowID: otherWindow, coordinator: editor)
        var canClose = false
        var completions = 0
        defer { gate.release(); coordinator.cancel() }
        coordinator.start(request: request, initialContext: probe.context,
            services: AppPushNavigationServices(resolveGroup: { _ in probe.group }, refresh: { _ in
                probe.refreshes += 1
                await gate.wait()
            }), currentContext: { probe.context },
            protect: { operation in
                inbox.handoffForPush(request: request, windowID: claimant, then: operation,
                    onCancel: { Issue.record("The reminder must retain its failed checkpoint") })
            }, activate: { _ in probe.activations += 1; return probe.context },
            complete: { context, message in
                probe.completedContext = context
                probe.message = message
                completions += 1
                inbox.complete(requestID: request.id, windowID: claimant)
                completed.increment()
            }, admission: { _ in nil })
        try await dataSafetyEventually("Reminder refresh did not start") { gate.isHolding }
        editor.register(id: session, close: { canClose }, dismiss: { dismiss.increment() })
        gate.release()
        try await dataSafetyEventually("New editor checkpoint was not required") { editor.checkpointFailed }
        inbox.resumeDeliveryAfterRefresh()
        #expect(completions == 0 && inbox.pendingCount == 1)
        #expect(inbox.claim(windowID: otherWindow, isReady: true) == nil)
        canClose = true
        editor.retry()
        try await dismiss.wait()
        #expect(completions == 0 && editor.activeSessionID == session)
        editor.didDismiss(id: session)
        try await completed.wait()
        #expect(completions == 1 && probe.completedContext == probe.context)
        #expect(inbox.pendingCount == 0)
        editor.didDismiss(id: session)
        #expect(completions == 1)
    }
}

@MainActor
private final class ReminderNavigationProbe {
    let group = GroupContext(id: "reminder-target", name: "Erinnerungsgruppe", scope: .private,
                             zoneName: "group.reminder-target", ownerName: "owner")
    var context = MovieRatingWriteContext(groupId: "origin", activationID: UUID())
    var profileID = UUID()
    var profileEpoch = UUID()
    var completedContext: MovieRatingWriteContext?
    var message: String?
    var resolutions = 0
    var activations = 0
    var refreshes = 0
    var protections = 0
    var failures = 0

    var services: AppPushNavigationServices {
        AppPushNavigationServices(resolveGroup: { _ in
            self.resolutions += 1
            return self.group
        }, refresh: { _ in self.refreshes += 1 }, onFailure: { _ in
            self.failures += 1
            return true
        })
    }

    func request(in inbox: AppPushInbox) throws -> AppPushInbox.Request {
        let event = MovieNightReminderPlannerTestSupport.event(group: group.id)
        let payload = MovieNightReminderPayload(groupID: group.id, eventID: event.id,
            recipientID: profileID, choiceID: UUID(), scheduleGeneration: 1,
            term: try event.termIdentity())
        let origin = try #require(MovieNightReminderOpeningContext(requestID: payload.requestID, payload: payload))
        return try #require(inbox.enqueuePersonalReminder(origin))
    }

    func selectProfile(_ id: UUID) {
        profileID = id
        profileEpoch = UUID()
    }
}
