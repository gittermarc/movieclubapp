internal import SwiftUI

/// Each active restriction has one clear action; clearing one never changes the others.
struct ContentActiveFilterChips: View {
    let personName: String?
    let showsPersonalFilter: Bool
    let searchText: String
    let onClearPerson: () -> Void
    let onClearPersonal: () -> Void
    let onClearSearch: () -> Void
    var surfacePalette: AppearancePalette? = nil

    private var hasRestrictions: Bool {
        personName != nil || showsPersonalFilter || !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        if hasRestrictions {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if let personName {
                        restriction("Person: \(personName)", identifier: "person", action: onClearPerson)
                    }
                    if showsPersonalFilter {
                        restriction("Meine Bewertung fehlt", identifier: "personal", action: onClearPersonal)
                    }
                    if !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        restriction("Suche: \(searchText)", identifier: "search", action: onClearSearch)
                    }
                }
            }
        }
    }

    private func restriction(_ title: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: "xmark.circle.fill")
                .font(.caption)
                .foregroundStyle(surfacePalette.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.foreground))
                .padding(.horizontal, 10)
                .frame(minWidth: 44, minHeight: 44)
                .background(surfacePalette?.softAccent ?? Color.secondary.opacity(0.08), in: Capsule())
                .overlay {
                    if let palette = surfacePalette {
                        Capsule()
                            .strokeBorder(palette.controlOutline,
                                          lineWidth: palette.accessibility.increasedContrast ? 2 : 1)
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), zurücksetzen")
        .accessibilityIdentifier("content.filter.clear.\(identifier)")
    }
}
