internal import SwiftUI

struct MovieSearchStickyHeaderView: View {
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
            if accessibility.reduceTransparency {
                Color(.systemBackground)
            } else {
                Rectangle().fill(.ultraThinMaterial)
            }
        }
        .overlay(alignment: .bottom) { Divider() }
    }

    private var searchField: some View {
        HStack(spacing: 4) {
            Group {
                if isLoading {
                    MovieSearchLoadingIndicator(title: "Filme werden gesucht")
                        .accessibilityIdentifier("discover.search.loading")
                } else {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
            }
            .frame(width: 24)
            TextField("Filmtitel suchen…", text: $query)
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
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Suche löschen")
                .accessibilityIdentifier("discover.search.clear")
            }
        }
        .padding(.horizontal, displaySettings.metrics.chipHorizontalPadding)
        .background(Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        .overlay {
            if accessibility.increasedContrast {
                RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius)
                    .strokeBorder(Color.primary, lineWidth: 1)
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
                .background(Color(.secondarySystemBackground),
                    in: RoundedRectangle(cornerRadius: displaySettings.pillCornerRadius))
        }
        .buttonStyle(.plain)
        .foregroundStyle(accessibility.increasedContrast ? Color.primary : displaySettings.tintColor)
        .accessibilityLabel("Medium scannen")
        .accessibilityIdentifier("discover.search.scan")
    }
}
