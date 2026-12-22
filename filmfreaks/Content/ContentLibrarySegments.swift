import Foundation
internal import SwiftUI
internal import UIKit

struct ContentLibraryModeColors {
    let active: AppearanceColorPair
    let rest: AppearanceColorPair

    init(palette: AppearancePalette) {
        active = palette.primaryAction ?? palette.selection
        rest = AppearanceColorPair(
            fill: palette.style == .driveIn ? palette.dateSurface : palette.card,
            foreground: palette.metadata
        )
    }
}

/// Keep native selection, VoiceOver and keyboard handling. Only this instance
/// receives the local title attributes and the two matching foreground colors.
struct ContentLibrarySegments: UIViewRepresentable {
    @Binding var selection: MovieListMode
    let colors: ContentLibraryModeColors
    let font: UIFont

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<MovieListMode>

        init(selection: Binding<MovieListMode>) { self.selection = selection }

        @objc func changed(_ sender: UISegmentedControl) {
            let index = sender.selectedSegmentIndex
            let modes = MovieListMode.allCases
            guard modes.indices.contains(index), selection.wrappedValue != modes[index] else { return }
            selection.wrappedValue = modes[index]
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(selection: $selection) }

    func makeUIView(context: Context) -> UISegmentedControl {
        let picker = UISegmentedControl(items: MovieListMode.allCases.map(\.rawValue))
        picker.accessibilityIdentifier = "content.list.mode"
        picker.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        return picker
    }

    func updateUIView(_ picker: UISegmentedControl, context: Context) {
        context.coordinator.selection = $selection
        configure(picker)
    }

    func configure(_ picker: UISegmentedControl) {
        picker.backgroundColor = UIColor(colors.rest.fill)
        picker.selectedSegmentTintColor = UIColor(colors.active.fill)
        picker.setTitleTextAttributes([.font: font, .foregroundColor: UIColor(colors.rest.foreground)], for: .normal)
        picker.setTitleTextAttributes([.font: font, .foregroundColor: UIColor(colors.active.foreground)], for: .selected)
        if let index = MovieListMode.allCases.firstIndex(of: selection), picker.selectedSegmentIndex != index {
            picker.selectedSegmentIndex = index
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UISegmentedControl, context: Context) -> CGSize? {
        let modes = MovieListMode.allCases
        let longest = modes.map { ($0.rawValue as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let minimum = (ceil(longest) + 22) * CGFloat(modes.count)
        let proposed = proposal.width ?? minimum
        return CGSize(width: proposed.isFinite ? max(minimum, proposed) : minimum,
                      height: max(44, ceil(font.lineHeight) + 12))
    }
}
