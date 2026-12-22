#if DEBUG && targetEnvironment(simulator)
import Foundation
internal import SwiftUI

/// Harness only. The settings path, selection, progress and review belong to the real shell.
@MainActor
struct AppShellUITestExportControls: View {
    @ObservedObject var fixture: AppShellUITestFixture
    @ObservedObject var session: AppShellUITestExport
    @ObservedObject var shell: AppShellState

    var body: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                if session.preparationFailed || fixture.preparationError != nil {
                    Text("Testdaten fehlen").accessibilityIdentifier("shell.fixture.error")
                } else if fixture.clubDataReady {
                    Text("Isoliert").accessibilityIdentifier("shell.fixture.ready")
                } else {
                    Text("Start").accessibilityIdentifier("shell.fixture.preparing")
                }
                Text(fixture.forcedWidth.map { String(Int($0)) } ?? "window")
                    .accessibilityIdentifier("shell.fixture.width")
                Text(fixture.fixtureNetworkAvailable ? "online" : "offline")
                    .accessibilityIdentifier("shell.fixture.network")
                Text(String(fixture.coordinatedRefreshCount)).accessibilityIdentifier("shell.fixture.refreshCount")
                Text(shell.selectedTab.rawValue).accessibilityIdentifier("shell.fixture.selectedTab")
                Text(String(shell.settingsPath.count)).accessibilityIdentifier("shell.fixture.settingsPathCount")
                Text(fixture.storeIdentity).accessibilityIdentifier("shell.fixture.storeIdentity")
                if session.isHolding {
                    Text("held").accessibilityIdentifier("shell.fixture.export.held")
                }
                if let receiver = session.receiver {
                    AppShellUITestExportReceiptLabel(receiver: receiver)
                }
            }
            .font(.system(size: 6))
            .lineLimit(1)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    if AppShellUITestConfiguration.usesExport,
                       ProcessInfo.processInfo.arguments.contains("-shell-ui-export-theme") {
                        ExportFixtureThemeSwitch(display: fixture.displaySettings)
                    }
                    action("Schmal", "resize.compact") { fixture.forcedWidth = 540 }
                    action("Fensterbreite", "resize.wide") { fixture.forcedWidth = nil }
                    action("Profil", "profile", perform: fixture.switchProfile)
                    action("Gruppe", "group", perform: switchGroup)
                }
            }
            .frame(height: 44)
            .accessibilityIdentifier("shell.fixture.controls")
        }
        .font(.caption2)
        .dynamicTypeSize(.medium)
        .padding(3)
        .background(.bar)
    }

    private func action(_ label: String, _ id: String, perform: @escaping () -> Void) -> some View {
        Button(label, action: perform)
            .buttonStyle(.bordered)
            .frame(minHeight: 44)
            .accessibilityIdentifier("shell.fixture.\(id)")
    }

    private func switchGroup() {
        let current = fixture.movieStore.currentGroupId
        let next = current == AppShellUITestFixture.groupA ? AppShellUITestFixture.groupB : AppShellUITestFixture.groupA
        guard let group = GroupContextStore.context(forGroupId: next,
            defaults: fixture.continuationResources.defaults) else { return }
        fixture.movieStore.activateGroup(id: group.id, name: group.name, refresh: false)
        fixture.synchronizeContext()
    }
}

@MainActor
private struct ExportFixtureThemeSwitch: View {
    @ObservedObject var display: DisplaySettings

    var body: some View {
        Button("Design") {
            display.applyPreset(display.surfaceStyle == .redCarpet ? .driveIn : .redCarpet)
        }
        .buttonStyle(.bordered)
        .frame(minHeight: 44)
        .accessibilityIdentifier("shell.fixture.export.theme")
        .accessibilityValue(Text(verbatim: display.surfaceStyle.rawValue))
    }
}

@MainActor
private struct AppShellUITestExportReceiptLabel: View {
    @ObservedObject var receiver: AppShellUITestExportReceiver

    var body: some View {
        Text(verbatim: receiver.receipt)
            .fixedSize()
            .frame(width: 56)
            .accessibilityIdentifier("shell.fixture.export.receipt")
    }
}
#endif
