internal import SwiftUI
internal import UIKit

/// The two segments share a binding with the regular picker. When the type
/// size outgrows the available column the same choices can wrap vertically.
struct ContentLibraryModeControl: View {
    @Binding var selection: MovieListMode
    let palette: AppearancePalette
    let design: DisplaySettings.FontDesignPreference
    @ScaledMetric(relativeTo: .subheadline) private var titleSize: CGFloat = 15

    private var titleFont: UIFont {
        let font = UIFont.systemFont(ofSize: titleSize, weight: .semibold)
        let face: UIFontDescriptor.SystemDesign
        switch design {
        case .system: return font
        case .rounded: face = .rounded
        case .serif: face = .serif
        }
        guard let descriptor = font.fontDescriptor.withDesign(face) else { return font }
        return UIFont(descriptor: descriptor, size: titleSize)
    }

    var body: some View {
        let ink = ContentLibraryModeColors(palette: palette)
        ViewThatFits(in: .horizontal) {
            ContentLibrarySegments(selection: $selection, colors: ink, font: titleFont)
                .frame(maxWidth: .infinity)
            VStack(spacing: 4) {
                ForEach(MovieListMode.allCases) { mode in
                    let selected = selection == mode
                    Button { selection = mode } label: {
                        HStack(spacing: 4) {
                            if selected { Image(systemName: "checkmark").accessibilityHidden(true) }
                            Text(mode.rawValue).fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selected ? ink.active.foreground : ink.rest.foreground)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(selected ? ink.active.fill : ink.rest.fill, in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("content.list.mode")
        }
        .frame(maxWidth: .infinity)
        .overlay {
            if palette.accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(palette.controlOutline, lineWidth: 2)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}
