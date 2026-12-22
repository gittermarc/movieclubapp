internal import SwiftUI

struct MovieSearchStickyHeaderView: View {
    @MovieSearchTheme private var theme
    @EnvironmentObject private var displaySettings: DisplaySettings
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.layoutDirection) private var direction
    @MovieDetailAccessibility private var accessibility
    @ScaledMetric(relativeTo: .body) private var searchMinimum: CGFloat = 164

    @Binding var query: String
    let isLoading: Bool
    let focusBinding: FocusState<Bool>.Binding
    let onSubmit: () -> Void
    let onClear: () -> Void
    let onScanTap: () -> Void

    var body: some View {
        VStack(spacing: displaySettings.metrics.cardInnerSpacing) {
            MovieSearchAdaptiveRow(primaryMinimum: searchMinimum,
                spacing: displaySettings.metrics.cardInnerSpacing,
                forceVertical: dynamicTypeSize.isAccessibilitySize, direction: direction) {
                searchField
                scannerButton
            }
        }
        .padding(.horizontal)
        .padding(.vertical, displaySettings.metrics.compactRowVerticalPadding)
        .fontDesign(displaySettings.preferredFontDesign)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("discover.search.header")
        .background {
            if let surface = theme.palette {
                surface.header
            } else if accessibility.reduceTransparency || accessibility.increasedContrast {
                Color(.systemBackground)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
        .overlay(alignment: .bottom) {
            Divider().overlay(theme.palette?.separator ?? Color.clear).allowsHitTesting(false)
        }
    }

    private var searchField: some View {
        let placeholder = "Filmtitel suchen\u{2026}"
        let prompt: Text? = theme.palette.map { Text(placeholder).foregroundStyle($0.metadata) }
        return HStack(spacing: 4) {
            Group {
                if isLoading {
                    MovieSearchLoadingIndicator(title: "Filme werden gesucht")
                        .accessibilityIdentifier("discover.search.loading")
                } else {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(theme.metadata)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 24)
            TextField(placeholder, text: $query, prompt: prompt)
                .foregroundStyle(theme.text)
                .accessibilityIdentifier("discover.search.field")
                .focused(focusBinding)
                .textFieldStyle(.plain)
                .submitLabel(.search)
                .onSubmit(onSubmit)
                .frame(minHeight: 44)
                .layoutPriority(1)
            if !query.isEmpty {
                Button(action: onClear) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.metadata)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Suche löschen")
                .accessibilityIdentifier("discover.search.clear")
            }
        }
        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
        .background(theme.palette?.inset ?? Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        .overlay {
            if theme.palette != nil || accessibility.increasedContrast {
                let strong = accessibility.increasedContrast || focusBinding.wrappedValue
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .strokeBorder(theme.palette?.controlOutline ?? .primary, lineWidth: strong ? 2 : 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private var scannerButton: some View {
        Button(action: onScanTap) {
            Label("Scannen", systemImage: "text.viewfinder")
                .font(.footnote.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
                .frame(minHeight: 44)
                .searchControl(displaySettings)
        }
        .buttonStyle(.plain)
        .foregroundStyle(accessibility.increasedContrast ? Color.primary : displaySettings.tintColor)
        .accessibilityLabel("Medium scannen")
        .accessibilityIdentifier("discover.search.scan")
    }
}
