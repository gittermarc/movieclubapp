import CoreGraphics
internal import SwiftUI

extension View {
    /// Only fixed accessibility identifiers and layout roles, never displayed values.
    func collectionExportFootprint(_ role: String) -> some View {
        #if DEBUG && targetEnvironment(simulator)
        background { CollectionExportHostingProbe(role: role) }
        #else
        self
        #endif
    }
}

#if DEBUG && targetEnvironment(simulator)
typealias CollectionExportGeometrySink = @MainActor @Sendable (String, CGRect) -> Void

private nonisolated struct CollectionExportGeometryKey: EnvironmentKey {
    static let defaultValue: CollectionExportGeometrySink? = nil
}

extension EnvironmentValues {
    var collectionExportGeometry: CollectionExportGeometrySink? {
        get { self[CollectionExportGeometryKey.self] }
        set { self[CollectionExportGeometryKey.self] = newValue }
    }
}

private struct CollectionExportHostingProbe: View {
    let role: String
    @Environment(\.collectionExportGeometry) private var sink

    var body: some View {
        if let sink {
            Color.clear
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                    sink(role, frame)
                }
        }
    }
}
#endif
