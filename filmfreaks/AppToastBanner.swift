internal import SwiftUI

/// A presentation only. The existing center owns both the message and its lifetime.
struct AppToastBanner: View {
    let toast: Toast
    let onDismiss: () -> Void
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.movieClubAppearance) private var appearance

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: theme.palette == nil ? 16 : appearance?.settings.cardCornerRadius ?? 16,
                                     style: .continuous)
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            HStack(spacing: 0) {
                indicator
                if size.isAccessibilitySize {
                    Spacer(minLength: 0)
                    close
                }
            }
            ViewThatFits(in: .vertical) {
                copy
                ScrollView { copy }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !size.isAccessibilitySize { close }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(backing, in: shape)
        .overlay {
            if let palette = theme.palette {
                shape.strokeBorder(accessibility.increasedContrast ? palette.controlOutline : palette.separator,
                                   lineWidth: accessibility.increasedContrast ? 2 : 1)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
        }
        .shadow(radius: 10)
    }

    private var backing: AnyShapeStyle {
        if let palette = theme.palette { return AnyShapeStyle(palette.card) }
        if accessibility.reduceTransparency || accessibility.increasedContrast {
            return AnyShapeStyle(Color(.secondarySystemGroupedBackground))
        }
        return AnyShapeStyle(.ultraThinMaterial)
    }

    private var copy: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(toast.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
            if let message = toast.message, !message.isEmpty {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(theme.metadata)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private var indicator: some View {
        Group {
            if toast.style == .progress && !accessibility.reduceMotion {
                ProgressView().progressViewStyle(.circular)
            } else {
                Image(systemName: toast.style.iconSystemName)
                    .font(.headline)
                    .foregroundStyle(theme.palette?.accent ?? .primary)
            }
        }
        .accessibilityLabel(status)
    }

    private var status: Text {
        switch toast.style {
        case .progress: return Text("In Bearbeitung")
        case .success: return Text("Erfolgreich")
        case .error: return Text("Fehler")
        case .info: return Text("Hinweis")
        }
    }

    private var close: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.palette?.accent ?? .primary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Toast schließen")
    }
}
