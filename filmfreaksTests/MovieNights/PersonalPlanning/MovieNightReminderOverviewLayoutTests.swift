import Foundation
import UIKit
internal import SwiftUI
import Testing
@testable import filmfreaks

@MainActor
struct MovieNightReminderOverviewLayoutTests {
    @Test(arguments: [CGFloat(280), 320, 540, 768], [false, true])
    func projectedRowFitsActualWidthAndGrowsForLargeType(width: CGFloat, large: Bool) throws {
        let resources = DataSafetyResources(component: "reminder-overview-layout")
        defer { try? resources.dispose() }
        let event = MovieNightReminderPlannerTestSupport.event()
        var choice = MovieNightReminderPlannerTestSupport.choice(event)
        choice.evidence = MovieNightReminderEvidence(state: .ready, term: try event.termIdentity(),
            message: MovieNightReminderMessage(groupName: "Eine Gruppe mit einem langen vollständigen Namen",
                memberName: "Ein Profil mit einem langen vollständigen Namen",
                movieTitle: "Ein langer Filmabendtitel für kleine iPhones und schmale Fenster auf dem iPad",
                note: nil))
        let status = MovieNightReminderStatus(kind: .deferred, title: "Kapazität zurückgestellt",
            detail: "Frühere planbare Hinweise haben Vorrang. Dein Wunsch bleibt gespeichert und wird beim nächsten Abgleich erneut berücksichtigt.",
            systemImage: "tray.full")
        let row = MovieNightReminderRow(choice: choice, status: status)
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let content = MovieNightReminderOverviewRow(row: row, canOpen: true, onOpen: {})
            .environmentObject(DisplaySettings(defaults: resources.defaults))
            .environment(\.locale, calendar.locale!)
            .environment(\.calendar, calendar)
            .environment(\.timeZone, calendar.timeZone)
            .environment(\.dynamicTypeSize, large ? .accessibility5 : .large)
            .environment(\.movieDetailAccessibilityOverride, MovieDetailAccessibilitySettings(
                reduceMotion: true, reduceTransparency: true, increasedContrast: true))
        let host = UIHostingController(rootView: content)
        let first = host.sizeThatFits(in: CGSize(width: width, height: 100_000))
        let second = host.sizeThatFits(in: CGSize(width: width, height: 200_000))

        #expect(first.width.isFinite && first.height.isFinite)
        #expect(first.width > 0 && first.width <= width + 1)
        #expect(first.height >= 44)
        #expect(abs(first.height - second.height) <= 1)
    }
}
