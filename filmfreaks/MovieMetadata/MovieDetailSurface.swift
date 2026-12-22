internal import SwiftUI

struct MovieDetailCanvas: View {
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        Group {
            if accessibility.increasedContrast || accessibility.reduceTransparency {
                theme.palette?.canvas ?? Color(.systemBackground)
            } else if let palette = theme.palette {
                LinearGradient(colors: [palette.header, palette.canvas, palette.canvas],
                               startPoint: .top, endPoint: .bottom)
            } else {
                LinearGradient(colors: [Color(.systemBackground), Color(.systemGroupedBackground)],
                               startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct MovieDetailBar: ViewModifier {
    @MovieDetailTheme private var theme
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        content.background {
            if let palette = theme.palette {
                Color.clear
                    .toolbarBackground(palette.header, for: .navigationBar)
                    .toolbarBackground(.visible, for: .navigationBar)
                    .toolbarColorScheme(scheme, for: .navigationBar)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }
}

struct MovieDetailSurface: ViewModifier {
    var inset = false
    var standard = Color(.secondarySystemBackground)
    var radius: CGFloat = 14
    @Environment(\.movieClubAppearance) private var host
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    func body(content: Content) -> some View {
        let corner = theme.palette == nil ? radius : host?.settings.cardCornerRadius ?? radius
        let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
        content
            .background(theme.surface(inset: inset, standard: standard), in: shape)
            .overlay(alignment: .bottom) {
                if let palette = theme.palette {
                    if accessibility.increasedContrast {
                        shape.strokeBorder(palette.controlOutline, lineWidth: 2)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    } else if theme.plain && !inset {
                        Rectangle().fill(palette.separator).frame(height: 1)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    } else {
                        shape.strokeBorder(palette.decorativeLine, lineWidth: 1)
                            .allowsHitTesting(false).accessibilityHidden(true)
                    }
                }
            }
    }
}

struct MovieDetailForm: ViewModifier {
    @MovieDetailTheme private var theme

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(theme.palette == nil ? .automatic : .hidden)
            .background {
                if let palette = theme.palette {
                    palette.canvas.ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .modifier(MovieDetailBar())
    }
}
