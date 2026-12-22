import Foundation
internal import SwiftUI

/// The row is addressed by UUID even when editing reorders the list.
struct MovieNightPollOptionFieldsView: View {
    @MovieNightTheme private var theme
    @Environment(\.timeZone) private var deviceTimeZone
    @Environment(\.dynamicTypeSize) private var size
    @EnvironmentObject private var display: DisplaySettings
    let option: MovieNightPollOptionDraft
    let planningTimeZoneID: String
    let expired: Bool
    let onEdit: () -> Void
    let onRemove: () -> Void

    var body: some View {
        let label = MovieNightPollTimeLabel(date: option.value.startDate,
            planningTimeZoneID: planningTimeZoneID, deviceTimeZone: deviceTimeZone)
        let origin = option.isShared ? "Gemeinsame Startzeit" : "Einzelzeit"
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(spacing: 6))
        layout {
            Button(action: onEdit) {
                VStack(alignment: .leading, spacing: 4) {
                    MovieNightPollTimeText(time: label)
                        .font(.subheadline.weight(.semibold)).monospacedDigit()
                    Label(origin, systemImage: "chevron.down")
                        .font(.caption).foregroundStyle(theme.accent)
                    if expired {
                        Text("Die Zeit ist verstrichen. Ändere oder entferne den Termin.")
                            .font(.callout.weight(.semibold))
                    }
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label.accessibilityLabel + ", " + origin + (expired ? ", verstrichen" : ""))
            .accessibilityHint("Uhrzeit ändern oder eine weitere Uhrzeit hinzufügen")
            .accessibilityIdentifier("movieNight.poll.selection.edit." + option.key)
            Button(action: onRemove) {
                HStack {
                    Image(systemName: "xmark")
                    if size.isAccessibilitySize { Text("Entfernen") }
                }
                .font(.callout.weight(.semibold))
                .foregroundStyle(theme.accent)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(label.accessibilityLabel + " entfernen")
            .accessibilityIdentifier("movieNight.poll.selection.remove." + option.key)
        }
        .padding(.horizontal, display.metrics.cardPadding)
        .padding(.vertical, 8)
        .movieNightInsetSurface()
    }
}
