//
//  ContentHeaderView.swift
//  filmfreaks
//
//  Created by Marc Fechner on 05.02.26.
//

internal import SwiftUI

/// Film-specific list mode, counts, filters, sorting, view choice and sync status.
/// Group/member/activity context and onboarding are owned above the library.
struct ContentHeaderView: View {

    let activeListTotalCount: Int

    // MARK: - Mode (Watched / Backlog)

    @Binding var selectedMode: MovieListMode
    let onModeChanged: () -> Void

    // MARK: - Controls

    let metrics: DisplaySettings.LayoutMetrics
    @Binding var selectedSort: MovieSortOption
    @Binding var filterByUser: User?
    let users: [User]
    let filterLabelText: String
    let filterHintText: String?
    @Binding var viewStyleRaw: String
    let selectedViewStyle: MovieViewStyle

    // MARK: - Sync

    let isConnected: Bool
    let isSyncing: Bool
    let pendingChangesCount: Int
    let lastError: String?
    var personalRatingFilter: Binding<ContentPersonalRatingFilter> = .constant(.all)
    var activeSearchText: Binding<String> = .constant("")
    var activeListResultCount: Int? = nil
    var isResultCountCurrent: Bool = true
    var clubOrder: Binding<Bool>? = nil
    var surfacePalette: AppearancePalette? = nil
    var fontPreference: DisplaySettings.FontDesignPreference? = nil
    @Environment(\.movieClubAppearance) private var host
    var reader = AppearancePaletteReader()

    private var surface: AppearancePalette? {
        surfacePalette ?? reader.current?.shellSurface
    }

    private var countPresentation: ContentListCountPresentation {
        ContentListCountPresentation.make(
            totalCount: activeListTotalCount,
            resultCount: activeListResultCount,
            hasRestrictions: filterByUser != nil
                || !activeSearchText.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || (selectedMode == .watched && personalRatingFilter.wrappedValue == .missingOwnRating),
            isCurrent: isResultCountCurrent
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    modePicker
                    countText
                        .fixedSize(horizontal: true, vertical: true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    modePicker
                    countText
                }
            }
            .padding(.horizontal)
            .padding(.top, 6)
            .onChange(of: selectedMode) { _, _ in
                onModeChanged()
            }

            ContentControlsBarView(
                metrics: metrics,
                selectedSort: $selectedSort,
                filterByUser: $filterByUser,
                users: users,
                filterLabelText: filterLabelText,
                filterHintText: filterHintText,
                viewStyleRaw: $viewStyleRaw,
                selectedViewStyle: selectedViewStyle,
                selectedMode: selectedMode,
                personalRatingFilter: personalRatingFilter,
                activeSearchText: activeSearchText,
                clubOrder: clubOrder,
                surfacePalette: surface
            )
            .padding(.horizontal)
            .padding(.top, 4)
            .padding(.bottom, 2)

            ContentSyncStatusLineView(
                isConnected: isConnected,
                isSyncing: isSyncing,
                pendingChangesCount: pendingChangesCount,
                lastError: lastError,
                surfacePalette: surface
            )
        }
        .background(surface?.canvas ?? Color.clear)
    }

    @ViewBuilder
    private var modePicker: some View {
        if let surface {
            ContentLibraryModeControl(
                selection: $selectedMode, palette: surface,
                design: fontPreference ?? host?.settings.fontDesign ?? .system
            )
        } else {
            Picker("Liste", selection: $selectedMode) {
                ForEach(MovieListMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .frame(minWidth: 190, maxWidth: .infinity)
            .accessibilityIdentifier("content.list.mode")
        }
    }

    private var countText: some View {
        Text(countPresentation.text)
            .monospacedDigit()
            .font(.caption)
            .foregroundStyle(surface.map { AnyShapeStyle($0.metadata) } ?? AnyShapeStyle(.secondary))
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityLabel(countPresentation.accessibilityLabel)
            .accessibilityIdentifier("content.list.resultCount")
    }
}
