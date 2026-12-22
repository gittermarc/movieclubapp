import Foundation
internal import SwiftUI

private struct ClubHomeLayoutTestProbe: ViewModifier {
    let section: String
    #if DEBUG
    @State private var instance = UUID()
    #endif

    func body(content: Content) -> some View {
        #if DEBUG
        content.overlay(alignment: .topLeading) {
            if AppShellUITestConfiguration.isEnabled, AppShellUITestConfiguration.probesClubLayout {
                GeometryReader { geometry in
                    let frame = geometry.frame(in: .named("club.dashboard"))
                    Text([instance.uuidString, String(Double(frame.minX)), String(Double(frame.minY)),
                          String(Double(frame.width)), String(Double(frame.height))].joined(separator: "|"))
                        .font(.system(size: 3))
                        .foregroundStyle(Color.clear)
                        .accessibilityIdentifier("shell.club.layout.\(section)")
                        .accessibilityValue(frame.minX > 0.5 ? "column" : "stack")
                        .allowsHitTesting(false)
                }
            }
        }
        #else
        content
        #endif
    }
}

extension View {
    func clubHomeLayoutTestProbe(_ section: String) -> some View {
        modifier(ClubHomeLayoutTestProbe(section: section))
    }
}
