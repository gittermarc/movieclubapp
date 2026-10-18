internal import SwiftUI

/// The minimum hit area belongs to the native button label, not just to an
/// outer layout frame. Multiline labels retain their natural height.
struct ClubHomeSecondaryButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 44, minHeight: 44, alignment: .leading)
        }
        .buttonStyle(.bordered)
    }
}
