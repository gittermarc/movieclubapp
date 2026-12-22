internal import SwiftUI

/// One navigation context for the compact editor, group ratings and full reviews.
/// The shared flow session remains the sole owner of editable rating content.
struct MovieRatingsSheetView: View {
    @EnvironmentObject private var displaySettings: DisplaySettings
    @EnvironmentObject private var userStore: UserStore
    @Environment(\.dismiss) private var dismiss
    private var reader = AppearancePaletteReader()
    @Binding var movie: Movie
    @ObservedObject var draftEditor: RatingDraftEditor
    var isEditorContextCurrent: Bool = true
    var saveFeedbackText: String? = nil
    var onClose: (() async -> Bool)? = nil
    var entry: MovieRatingFlowRequest.Entry = .ownRating
    var onEdit: () -> Void = {}
    var eligibleMembers: [User] = []
    var onSelectMember: ((UUID) async -> Bool)? = nil
    var isSelectingMember: Bool = false
    var memberSelectionError: String? = nil
    var isNavigationTransitioning: Bool = false
    var isNavigationHeld: Bool = false
    var uiDefaults: UserDefaults = DataSafetyRuntime.defaults
    var continuation: MovieRatingContinuationPresentation? = nil
    var onSaveAndContinue: (() -> Void)? = nil
    let onSave: () -> Void

    @Namespace private var reviewTransitionNamespace
    @State private var reviewPath: [MovieRatingReviewRoute] = []
    @State private var selectedArea: MovieRatingFlowRequest.Entry
    @State private var isClosing = false

    init(
        movie: Binding<Movie>, draftEditor: RatingDraftEditor,
        isEditorContextCurrent: Bool = true, saveFeedbackText: String? = nil,
        onClose: (() async -> Bool)? = nil, entry: MovieRatingFlowRequest.Entry = .ownRating,
        onEdit: @escaping () -> Void = {}, eligibleMembers: [User] = [],
        onSelectMember: ((UUID) async -> Bool)? = nil, isSelectingMember: Bool = false,
        memberSelectionError: String? = nil, isNavigationTransitioning: Bool = false,
        isNavigationHeld: Bool = false,
        uiDefaults: UserDefaults = DataSafetyRuntime.defaults,
        continuation: MovieRatingContinuationPresentation? = nil,
        onSaveAndContinue: (() -> Void)? = nil,
        onSave: @escaping () -> Void
    ) {
        _movie = movie
        self.draftEditor = draftEditor
        self.isEditorContextCurrent = isEditorContextCurrent
        self.saveFeedbackText = saveFeedbackText
        self.onClose = onClose
        self.entry = entry
        self.onEdit = onEdit
        self.eligibleMembers = eligibleMembers
        self.onSelectMember = onSelectMember
        self.isSelectingMember = isSelectingMember
        self.memberSelectionError = memberSelectionError
        self.isNavigationTransitioning = isNavigationTransitioning
        self.isNavigationHeld = isNavigationHeld
        self.uiDefaults = uiDefaults
        self.continuation = continuation
        self.onSaveAndContinue = onSaveAndContinue
        self.onSave = onSave
        _selectedArea = State(initialValue: entry)
    }

    // The modifier below supplies the descendants. The sheet itself can
    // also be hosted directly with only the existing settings object.
    private var palette: AppearancePalette? {
        reader.customPalette(for: displaySettings)?.shellSurface
    }

    var body: some View {
        NavigationStack(path: $reviewPath) {
            VStack(spacing: 0) {
                areaPicker
                ScrollView {
                    Group {
                        if selectedArea == .ownRating { ownRatingContent }
                        else { groupRatingsContent }
                    }
                    .frame(maxWidth: 660)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(palette?.canvas ?? Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if selectedArea == .ownRating, reviewPath.isEmpty {
                    MovieRatingSaveBar(
                        editor: draftEditor, isContextCurrent: isEditorContextCurrent,
                        isBusy: isClosing || isSelectingMember || isNavigationTransitioning || continuation?.isBusy == true,
                        feedbackText: saveFeedbackText, onSave: onSave,
                        continuation: continuation, onSaveAndContinue: onSaveAndContinue
                    )
                }
            }
            .navigationTitle("Bewertungen")
            .navigationBarTitleDisplayMode(.inline)
            .modifier(MovieDetailBar())
            .navigationDestination(for: MovieRatingReviewRoute.self) { route in
                MovieRatingReviewDestinationView(
                    movie: movie, route: route,
                    reviewTransitionNamespace: reviewTransitionNamespace
                )
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if reviewPath.isEmpty {
                        Button("Schließen", action: close)
                            .disabled(isClosing || isSelectingMember || isNavigationTransitioning || continuation?.isBusy == true)
                            .accessibilityIdentifier("rating.editor.close")
                    }
                }
            }
        }
        .modifier(MovieDetailAppearance())
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isClosing || isSelectingMember || isNavigationTransitioning || isNavigationHeld || continuation?.isBusy == true)
    }

    private var areaPicker: some View {
        Picker("Bewertungsbereich", selection: $selectedArea) {
            Text("Meine Bewertung")
                .tag(MovieRatingFlowRequest.Entry.ownRating)
                .accessibilityIdentifier("rating.area.own")
            Text("Gruppe")
                .tag(MovieRatingFlowRequest.Entry.groupRatings)
                .accessibilityIdentifier("rating.area.group")
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 660)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity)
        .background(palette?.header ?? Color.clear)
        .overlay(alignment: .bottom) {
            if let palette {
                Rectangle().fill(palette.separator).frame(height: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    // Keep identifiers on the two picker segments and on the individual controls.
    // An identifier on either stack can replace the identifiers of its children.
    private var ownRatingContent: some View {
        VStack(alignment: .leading, spacing: 20) {
            MovieRatingCompactHeaderView(movie: movie)
            MovieRatingMemberSelectionView(
                members: eligibleMembers,
                selectedMember: eligibleMembers.first { $0.id == userStore.selectedUser?.id },
                groupId: userStore.currentGroupId, tintColor: palette?.accent ?? displaySettings.tintColor,
                isSelecting: isSelectingMember, errorMessage: memberSelectionError,
                onSelect: onSelectMember
            )
            .disabled(isNavigationTransitioning)
            if !isEditorContextCurrent || draftEditor.isLoading {
                ProgressView("Bewertung wird geladen")
                    .foregroundStyle(palette?.text ?? .primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                let input = MovieRatingInputBindings(editor: draftEditor, onEdit: onEdit)
                MovieDetailRatingInputSection(
                    hasSelectedUser: draftEditor.context != nil,
                    localScores: input.scores, localComment: input.comment, localFazitScore: input.fazit,
                    uiDefaults: uiDefaults
                )
                .disabled(!draftEditor.canEdit || isClosing || isSelectingMember || isNavigationTransitioning)
                MovieRatingDraftStatusView(editor: draftEditor)
                    .disabled(isClosing || isSelectingMember || draftEditor.isSaving || isNavigationTransitioning)
            }
        }
    }

    private var groupRatingsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(movie.title)
                .font(.title3.weight(.semibold))
                .foregroundStyle(palette?.text ?? .primary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("rating.flow.movieTitle")
            MovieDetailRatingsListSection(
                ratings: movie.ratings, selectedUserID: userStore.selectedUser?.id,
                selectedUserName: userStore.selectedUser?.name,
                reviewTransitionNamespace: reviewTransitionNamespace
            )
        }
    }

    private func close() {
        isClosing = true
        Task {
            let saved: Bool
            if let onClose { saved = await onClose() }
            else { saved = await draftEditor.flush() }
            isClosing = false
            if saved { dismiss() }
        }
    }
}

/// A control can echo a value set by the editor during save cleanup. Only a
/// change accepted by the editor may clear the current submission feedback.
@MainActor
struct MovieRatingInputBindings {
    let editor: RatingDraftEditor
    let onEdit: () -> Void

    var scores: Binding<[RatingCriterion: Int]> {
        Binding(get: { editor.content.scores }, set: { value in edit { editor.editScores(value) } })
    }

    var comment: Binding<String> {
        Binding(get: { editor.content.comment }, set: { value in edit { editor.editComment(value) } })
    }

    var fazit: Binding<Int?> {
        Binding(get: { editor.content.fazitScore }, set: { value in edit { editor.editFazit(value) } })
    }

    private func edit(_ update: () -> Void) {
        let previous = editor.inputRevision
        update()
        if editor.inputRevision != previous { onEdit() }
    }
}
