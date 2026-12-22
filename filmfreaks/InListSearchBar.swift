//
//  InListSearchBar.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI


struct InListSearchBar: View {

    let placeholder: String
    @Binding var text: String
    @FocusState.Binding var isFocused: Bool
    let metrics: DisplaySettings.LayoutMetrics
    var surfacePalette: AppearancePalette? = nil
    var reader = AppearancePaletteReader()
    @MovieDetailAccessibility private var accessibility
    @Environment(\.dynamicTypeSize) private var size

    private var isActive: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        let surface = surfacePalette ?? reader.current?.shellSurface
        let ink = surface.map { AnyShapeStyle($0.metadata) } ?? AnyShapeStyle(.secondary)
        let shape = Capsule(style: .continuous)
        let high = accessibility.increasedContrast
        let opaque = high || accessibility.reduceTransparency
        let shadow = surface == nil && !opaque ? Color.black.opacity(0.08) : Color.clear
        HStack(spacing: surface == nil ? 10 : metrics.chipContentSpacing) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(ink)
                .accessibilityHidden(true)
                .onTapGesture { isFocused = true }

            TextField(placeholder, text: $text, prompt: surface.map { Text(placeholder).foregroundStyle($0.metadata) })
                .focused($isFocused)
                .foregroundStyle(surface?.text ?? .primary)
                .submitLabel(.search)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .lineLimit(1)
                .frame(minWidth: 0, maxWidth: .infinity, minHeight: surface == nil ? nil : 44)
                .accessibilityLabel(placeholder)
                .accessibilityIdentifier(surface == nil ? placeholder : "content.list.search")

            if isActive {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(ink)
                        .font(.title3)
                        .frame(minWidth: surface == nil ? nil : 44, minHeight: surface == nil ? nil : 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Suche löschen")
                .accessibilityIdentifier(surface == nil ? "Suche löschen" : "content.list.search.clear")
            }

            if isFocused {
                Button {
                    isFocused = false
                } label: {
                    Group {
                        if surface != nil && size.isAccessibilitySize {
                            Image(systemName: "keyboard.chevron.compact.down")
                        } else {
                            Text("Abbrechen")
                        }
                    }
                    .frame(minWidth: surface == nil ? nil : 44, minHeight: surface == nil ? nil : 44)
                    .contentShape(Rectangle())
                }
                .font(.subheadline)
                .foregroundStyle(surface.map { AnyShapeStyle($0.accent) } ?? AnyShapeStyle(.tint))
                .accessibilityLabel("Abbrechen")
                .accessibilityIdentifier(surface == nil ? "Abbrechen" : "content.list.search.cancel")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, surface == nil ? max(CGFloat(8), metrics.chipVerticalPadding - 1) : 2)
        .background {
            shape.fill(backgroundStyle(surface, opaque: opaque))
                .onTapGesture { isFocused = true }
        }
        .overlay {
            shape.strokeBorder(surface?.controlOutline ?? (high ? .primary : Color.black.opacity(0.08)),
                               lineWidth: high || (surface != nil && isFocused) ? 2 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .shadow(color: shadow, radius: 10, x: 0, y: 4)
        .padding(.horizontal)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }

    private func backgroundStyle(_ palette: AppearancePalette?, opaque: Bool) -> AnyShapeStyle {
        if let palette { return AnyShapeStyle(palette.card) }
        if opaque { return AnyShapeStyle(Color(.secondarySystemBackground)) }
        return AnyShapeStyle(.ultraThinMaterial)
    }
}
