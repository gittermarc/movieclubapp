#if DEBUG
import Foundation

extension AppShellUITestFixture {
    var planningAccess: MovieNightPlanningAccess {
        let control = completionControl
        return MovieNightPlanningAccess(authorization: { _ in control.ticket }, verify: { _ in })
    }

    /// Same explicit isolated shell session and existing owners. Seed once,
    /// confirm the fixture file before UI actions, and preserve restart writes.
    func preparePlanningRevisionTesting() async {
        guard !planningRevisionFixturePrepared else { return }
        let context = movieStore.ratingWriteContext
        await movieNightStore.initialLoadTask?.value
        guard movieStore.ratingWriteContext == context else { return }
        if !AppShellUITestConfiguration.usesClubHomeData { userStore.activate(context: context) }
        movieNightStore.activate(context: context)
        guard AppShellUITestConfiguration.usesClubHomeData || AppShellUITestPlanningData.isEnabled else {
            planningRevisionFixturePrepared = true
            return
        }
        let defaults = AppShellUITestConfiguration.defaults
        let marker = AppShellUITestConfiguration.usesClubHomeData
            ? "PlanningRevision_ClubSeeded" : "PlanningRevision_DataSeeded"
        if defaults.bool(forKey: marker) {
            planningRevisionFixturePrepared = true
            return
        }
        if AppShellUITestPlanningData.isEnabled && !AppShellUITestConfiguration.usesClubHomeData {
            for group in [Self.groupA, Self.groupB] {
                movieNightStore.eventsByGroup[group] = AppShellUITestPlanningData.events(groupID: group)
            }
        }
        movieNightStore.persist()
        await movieNightStore.flushPendingPersistence()
        do {
            let saved = try await movieNightStore.persistence.loadConfirmed()
            guard movieStore.ratingWriteContext == context else { return }
            movieNightStore.eventsByGroup = saved.eventsByGroup
            movieNightStore.responsesByGroup = saved.responsesByGroup
            movieNightStore.activityByGroup = saved.activityByGroup
            movieNightStore.adoptPlanningRecords(saved.planningRecords)
            defaults.set(true, forKey: marker)
            planningRevisionFixturePrepared = true
        } catch { continuationPreparationError = error.localizedDescription }
    }
}
#endif
