internal import SwiftUI

/// Native menus keep filtering, sorting and presentation reachable at every text size.
struct ContentControlsBarView: View {
    let metrics: DisplaySettings.LayoutMetrics
    @Binding var selectedSort: MovieSortOption
    @Binding var filterByUser: User?
    let users: [User]
    let filterLabelText: String
    let filterHintText: String?
    @Binding var viewStyleRaw: String
    let selectedViewStyle: MovieViewStyle
    var selectedMode: MovieListMode = .watched
    var personalRatingFilter: Binding<ContentPersonalRatingFilter> = .constant(.all)
    var activeSearchText: Binding<String> = .constant("")

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 8) {
                filterAndSortMenu
                Spacer(minLength: 0)
                viewMenu
            }

            ContentActiveFilterChips(
                personName: filterByUser == nil ? nil : filterLabelText,
                showsPersonalFilter: selectedMode == .watched && personalRatingFilter.wrappedValue == .missingOwnRating,
                searchText: activeSearchText.wrappedValue,
                onClearPerson: { filterByUser = nil },
                onClearPersonal: { personalRatingFilter.wrappedValue = .all },
                onClearSearch: { activeSearchText.wrappedValue = "" }
            )
        }
    }

    private var filterAndSortMenu: some View {
        Menu {
            Section("Filter") {
                Menu {
                    Button {
                        filterByUser = nil
                    } label: {
                        selectionLabel("Alle", isSelected: filterByUser == nil)
                    }
                    .accessibilityIdentifier("content.filter.person.all")

                    if users.isEmpty {
                        Text("Keine Mitglieder")
                    } else {
                        ForEach(users) { user in
                            Button {
                                filterByUser = user
                            } label: {
                                selectionLabel(user.name, isSelected: filterByUser?.id == user.id)
                            }
                            .accessibilityIdentifier("content.filter.person.\(user.id.uuidString)")
                        }
                    }
                } label: {
                    Label(selectedMode == .watched ? "Bewertet von" : "Vorgeschlagen von", systemImage: "person")
                }
                .accessibilityIdentifier("content.filter.person")

                if selectedMode == .watched {
                    Toggle("Meine Bewertung fehlt", isOn: Binding(
                        get: { personalRatingFilter.wrappedValue == .missingOwnRating },
                        set: { personalRatingFilter.wrappedValue = $0 ? .missingOwnRating : .all }
                    ))
                    .accessibilityHint("Zeigt gesehene Filme ohne deinen ausdrücklich gespeicherten Beitrag.")
                    .accessibilityIdentifier("content.filter.missingOwnRating")
                }
            }

            Section("Sortierung") {
                ForEach(MovieSortOption.options(for: selectedMode)) { option in
                    Button {
                        selectedSort = option
                    } label: {
                        selectionLabel(option.rawValue, isSelected: selectedSort == option)
                    }
                    .accessibilityIdentifier("content.sort.\(String(describing: option))")
                    .accessibilityValue(selectedSort == option ? "Ausgewählt" : "")
                }
            }
        } label: {
            Label("Filter & Sortierung", systemImage: "line.3.horizontal.decrease")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityIdentifier("content.controls.filterSort")
        // Native menu actions may omit their value. Announce the active sort
        // on the persistent control, including when the menu is closed.
        .accessibilityValue(Text("Ausgewählt: \(selectedSort.rawValue)"))
        .accessibilityHint(filterHintText ?? "Personenfilter und Sortierung auswählen")
    }

    private var viewMenu: some View {
        Menu {
            ForEach(MovieViewStyle.allCases) { style in
                Button {
                    viewStyleRaw = style.rawValue
                } label: {
                    Label(style.rawValue, systemImage: style == selectedViewStyle ? "checkmark" : style.icon)
                }
                .accessibilityIdentifier("content.view.\(String(describing: style))")
            }
        } label: {
            Label("Ansicht", systemImage: selectedViewStyle.icon)
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel("Ansicht")
        .accessibilityValue(selectedViewStyle.rawValue)
        .accessibilityIdentifier("content.controls.view")
    }

    @ViewBuilder
    private func selectionLabel(_ title: String, isSelected: Bool) -> some View {
        if isSelected {
            Label(title, systemImage: "checkmark")
        } else {
            Text(title)
        }
    }
}
