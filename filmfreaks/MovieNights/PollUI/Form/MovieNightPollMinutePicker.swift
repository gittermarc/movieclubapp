import Foundation
internal import SwiftUI

/// The two native controls produce numbers, never Date values. Even 02:30
/// in a skipped hour reaches the strict resolver unchanged.
struct MovieNightPollMinutePicker: View {
    @Binding var time: MovieNightPollStartTime
    @Environment(\.dynamicTypeSize) private var size
    @MovieNightTheme private var theme

    var body: some View {
        VStack(spacing: 8) {
            if size.isAccessibilitySize {
                menu(hour: true)
                menu(hour: false)
            } else {
                HStack(spacing: 4) {
                    wheel(hour: true)
                    Text(":").font(.title2.bold()).accessibilityHidden(true)
                    wheel(hour: false)
                }
            }
        }
        .padding(8)
        .movieNightInsetSurface()
    }

    private func menu(hour: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(hour ? "Stunde" : "Minute").font(.headline)
            picker(hour: hour)
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        }
    }

    private func wheel(hour: Bool) -> some View {
        VStack(spacing: 0) {
            Text(hour ? "Stunde" : "Minute")
                .font(.subheadline).foregroundStyle(theme.metadata)
            picker(hour: hour)
                .pickerStyle(.wheel)
                .frame(minWidth: 0, maxWidth: .infinity)
                .clipped()
                .contentShape(Rectangle())
        }
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    private func picker(hour: Bool) -> some View {
        let title = hour ? "Stunde" : "Minute"
        let selection = Binding<Int>(get: { hour ? time.hour : time.minute }, set: { value in
            time = MovieNightPollStartTime(hour: hour ? value : time.hour, minute: hour ? time.minute : value)
        })
        return Picker(title, selection: selection) {
            ForEach(0..<(hour ? 24 : 60), id: \.self) { value in
                Text(String(format: "%02d", value)).monospacedDigit().tag(value)
            }
        }
        .labelsHidden()
        .accessibilityLabel(title)
        .accessibilityIdentifier(hour ? "movieNight.poll.time.hour" : "movieNight.poll.time.minute")
    }
}
