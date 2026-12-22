//
//  QuickStartView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Lightweight onboarding sheet shown on first launch (or until dismissed).
///
/// Extracted from `ContentView.swift` to keep `ContentView` focused on layout & routing.
struct QuickStartView: View {

    var onOpenGroups: () -> Void
    var onOpenUsers: () -> Void
    var onOpenSearch: () -> Void
    var onDone: () -> Void

    @State private var page: Int = 0
    @MovieDetailTheme private var theme
    @MovieDetailAccessibility private var accessibility

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    QuickStartPager(page: $page)
                    actions
                }
                .appSectionReadableWidth()
                .padding(.top, 10)
            }
            .scrollBounceBehavior(.basedOnSize)
            .background((theme.palette?.canvas ?? .clear).ignoresSafeArea())
            .modifier(MovieDetailBar())
            .navigationTitle("Willkommen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") { onDone() }
                }
            }
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            if page == 0 {
                Button(action: onOpenGroups) {
                    Label("Gruppen verwalten", systemImage: "person.3.sequence.fill")
                        .frame(maxWidth: .infinity)
                }
                .appearancePrimaryAction()
            } else if page == 1 {
                Button(action: onOpenUsers) {
                    Label("Mitglieder hinzufügen", systemImage: "person.3")
                        .frame(maxWidth: .infinity)
                }
                .appearancePrimaryAction()
            } else {
                Button(action: onOpenSearch) {
                    Label("Film suchen", systemImage: "magnifyingglass")
                        .frame(maxWidth: .infinity)
                }
                .appearancePrimaryAction()
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { navigationActions }
                VStack(spacing: 8) { navigationActions }
            }
        }
        .lineLimit(nil)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    @ViewBuilder private var navigationActions: some View {
        Button("Überspringen", action: onDone)
            .appearanceSecondaryAction()
            .frame(minHeight: 44)

        Button(page == 2 ? "Fertig" : "Weiter") {
            if page == 2 {
                onDone()
            } else if accessibility.reduceMotion {
                page += 1
            } else {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                    page += 1
                }
            }
        }
        .appearanceSecondaryAction()
        .frame(minHeight: 44)
    }
}

#Preview {
    QuickStartView(
        onOpenGroups: {},
        onOpenUsers: {},
        onOpenSearch: {},
        onDone: {}
    )
}
