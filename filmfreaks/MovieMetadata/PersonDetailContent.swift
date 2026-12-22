internal import SwiftUI

/// The host keeps navigation, dismissal, task identity and disclosure state.
struct PersonDetailScroll<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @MovieDetailTheme private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding()
            .frame(maxWidth: 760, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("detail.person.scroll")
        .background {
            if theme.palette != nil { MovieDetailCanvas() }
        }
        .navigationTitle("Darsteller")
        .modifier(MovieDetailBar())
    }
}

struct PersonDetailContent: View {
    let isLoading: Bool
    let error: String?
    let details: TMDbPersonDetails?
    let fallbackName: String
    let role: String?
    /// Statistics always shows the full biography.
    let expansion: Binding<Bool>?
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility
    @Environment(\.movieClubAppearance) private var appearance

    var body: some View {
        if isLoading {
            HStack(spacing: 8) {
                if accessibility.reduceMotion {
                    Image(systemName: "hourglass").foregroundStyle(theme.action)
                } else {
                    ProgressView().tint(theme.palette?.accent)
                }
                Text("Personendaten werden geladen")
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 40)
            .accessibilityElement(children: .combine)
        } else if let error {
            Label {
                Text(error)
                    .foregroundStyle(theme.palette?.text ?? .red)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(theme.palette?.accent ?? .red)
            }
            .font(.subheadline)
            .padding(.top, 40)
            .accessibilityIdentifier("detail.person.error")
        } else if let details {
            PersonDetailPortrait(path: details.profile_path)
            PersonDetailIdentity(details: details, fallbackName: fallbackName, role: role)
                .padding(contentPadding)
                .modifier(MovieDetailSurface(standard: .clear, radius: 16))
            PersonDetailBiography(text: details.biography, expansion: expansion)
                .padding(contentPadding)
                .modifier(MovieDetailSurface(standard: .clear, radius: 16))
        } else {
            Text("Keine Personendaten geladen.")
                .font(.subheadline)
                .foregroundStyle(theme.metadata)
                .padding(.top, 40)
        }
    }

    private var contentPadding: CGFloat {
        theme.palette == nil ? 0 : (appearance?.settings.metrics.cardPadding ?? 12)
    }
}

private struct PersonDetailBiography: View {
    let text: String?
    let expansion: Binding<Bool>?
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        let expanded = expansion?.wrappedValue ?? true
        VStack(alignment: .leading, spacing: 10) {
            Text("Biografie")
                .font(.headline)
                .foregroundStyle(theme.text)
                .accessibilityAddTraits(.isHeader)
            if let biography = text?.trimmingCharacters(in: .whitespacesAndNewlines), !biography.isEmpty {
                Text(biography)
                    .font(expansion == nil ? .body : .subheadline)
                    .foregroundStyle(theme.text)
                    .lineLimit(expanded ? nil : 10)
                    .fixedSize(horizontal: false, vertical: true)
                if let expansion {
                    Button {
                        withAnimation(accessibility.reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                            expansion.wrappedValue.toggle()
                        }
                    } label: {
                        Label(expanded ? "Weniger anzeigen" : "Mehr anzeigen",
                              systemImage: expanded ? "chevron.up" : "chevron.down")
                            .font(.subheadline.weight(.semibold))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(minWidth: 44, minHeight: 44)
                            .modifier(MovieDetailActionLabel())
                    }
                    .buttonStyle(.plain)
                    .accessibilityValue(expanded ? "Ausgeklappt" : "Eingeklappt")
                    .accessibilityIdentifier("detail.person.biography.toggle")
                }
            } else {
                Text("Keine Biografie verfügbar.")
                    .font(.subheadline)
                    .foregroundStyle(theme.metadata)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
