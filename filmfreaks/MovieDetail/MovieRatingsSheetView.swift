//
//  MovieRatingsSheetView.swift
//  filmfreaks
//
//  Ratings moved out of MovieDetailView into a dedicated sheet.
//

internal import SwiftUI

/// Separates rating input + all individual ratings into a dedicated sheet.
/// The shared flow session handles submission; this view owns only presentation.
struct MovieRatingsSheetView: View {

    @EnvironmentObject private var displaySettings: DisplaySettings

    @Binding var movie: Movie

    @ObservedObject var draftEditor: RatingDraftEditor
    var isEditorContextCurrent: Bool = true
    var saveFeedbackText: String? = nil
    var onClose: (() async -> Bool)? = nil
    var entry: MovieRatingFlowRequest.Entry = .ownRating
    var onEdit: () -> Void = {}

    let onSave: () -> Void

    @EnvironmentObject private var userStore: UserStore
    @Environment(\.dismiss) private var dismiss
    @Namespace private var reviewTransitionNamespace
    @State private var reviewPath: [MovieRatingReviewRoute] = []
    @State private var selectedDetent: PresentationDetent = .medium
    @State private var isClosing = false

    var body: some View {
        NavigationStack(path: $reviewPath) {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color(.systemGroupedBackground)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollViewReader { scrollProxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {

                            headerCard

                            MovieDetailSectionCard(title: "Deine Bewertung") {
                                VStack(alignment: .leading, spacing: 10) {
                                    if let selectedUser = userStore.selectedUser {
                                        HStack(spacing: 8) {
                                            MemberAvatarView(
                                                member: selectedUser,
                                                groupId: userStore.currentGroupId,
                                                size: 34,
                                                tintColor: displaySettings.tintColor
                                            )

                                            Text("Als: \(selectedUser.name)")
                                                .font(.subheadline.weight(.semibold))

                                            Spacer(minLength: 0)

                                            if isEditorContextCurrent, draftEditor.hasDraft {
                                                Text("Entwurf")
                                                    .font(.caption.weight(.semibold))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(Color.orange.opacity(0.16))
                                                    .clipShape(Capsule())
                                            }
                                        }
                                    } else {
                                        HStack(spacing: 8) {
                                            Image(systemName: "person.crop.circle.badge.questionmark")
                                                .foregroundStyle(.secondary)
                                            Text("Wähle oben in der App eine Person aus, um zu bewerten.")
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    if !isEditorContextCurrent || draftEditor.isLoading {
                                        ProgressView("Bewertung wird geladen …")
                                    } else {
                                        MovieRatingDraftStatusView(editor: draftEditor)
                                        MovieDetailRatingInputSection(
                                            hasSelectedUser: draftEditor.context != nil,
                                            localScores: Binding(get: { draftEditor.content.scores }, set: { onEdit(); draftEditor.editScores($0) }),
                                            localComment: Binding(get: { draftEditor.content.comment }, set: { onEdit(); draftEditor.editComment($0) }),
                                            localFazitScore: Binding(get: { draftEditor.content.fazitScore }, set: { onEdit(); draftEditor.editFazit($0) }),
                                            hasPendingRatingChanges: draftEditor.hasPendingChanges,
                                            isSaveEnabled: draftEditor.canSubmit
                                        ) {
                                            onSave()
                                        }
                                        .disabled(!draftEditor.canEdit || isClosing)
                                    }

                                    if let saveFeedbackText {
                                        Text(saveFeedbackText)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                            .fixedSize(horizontal: false, vertical: true)
                                            .accessibilityIdentifier("rating.flow.feedback")
                                    }
                                }
                            }

                            MovieDetailSectionCard(title: "Alle Bewertungen") {
                                MovieDetailRatingsListSection(
                                    ratings: movie.ratings,
                                    selectedUserID: userStore.selectedUser?.id,
                                    selectedUserName: userStore.selectedUser?.name,
                                    reviewTransitionNamespace: reviewTransitionNamespace
                                )
                            }
                            .id(MovieRatingFlowRequest.Entry.groupRatings.rawValue)

                            Spacer(minLength: 0)
                        }
                        .padding()
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .task {
                        guard entry == .groupRatings else { return }
                        selectedDetent = .large
                        await Task.yield()
                        guard !Task.isCancelled else { return }
                        scrollProxy.scrollTo(MovieRatingFlowRequest.Entry.groupRatings.rawValue, anchor: .top)
                    }
                }
            }
            .navigationTitle("Bewertungen")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: MovieRatingReviewRoute.self) { route in
                reviewDestination(for: route)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if reviewPath.isEmpty {
                        Button("Schließen") {
                            isClosing = true
                            Task {
                                let saved: Bool
                                if let onClose { saved = await onClose() }
                                else { saved = await draftEditor.flush() }
                                isClosing = false
                                if saved { dismiss() }
                            }
                        }
                        .disabled(isClosing)
                        .accessibilityIdentifier("rating.editor.close")
                    }
                }
            }
        }
        .onChange(of: reviewPath) { _, newPath in
            if newPath.isEmpty == false {
                selectedDetent = .large
            }
        }
        .presentationDetents([.medium, .large], selection: $selectedDetent)
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled(isClosing)
    }

    private var headerCard: some View {
        MovieDetailSectionCard {
            HStack(alignment: .top, spacing: 12) {
                MovieRatingPosterThumbnailView(
                    movie: movie,
                    width: 68,
                    height: 100,
                    cornerRadius: 12
                )

                VStack(alignment: .leading, spacing: 8) {
                    Text(movie.title)
                        .font(.headline.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("rating.flow.movieTitle")

                    Text(movie.year)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 8) {
                        averageChip(
                            title: "Bewertung Ø",
                            value: movie.averageRating,
                            color: displaySettings.tintColor
                        )
                        averageChip(
                            title: "Fazit Ø",
                            value: movie.averageFazit,
                            color: MovieRatingFazitScale.color(
                                for: movie.averageFazit.map { Int($0.rounded()) }
                            )
                        )
                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 8) {
                        Image(systemName: "person.2.fill")
                            .foregroundStyle(.secondary)

                        Text("\(movie.ratings.count) \(movie.ratings.count == 1 ? "Bewertung" : "Bewertungen")")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Spacer(minLength: 0)
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }

    @ViewBuilder
    private func averageChip(title: String, value: Double?, color: Color) -> some View {
        if let value {
            Text(String(format: "\(title) %.1f", value))
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(color.opacity(0.14))
                .clipShape(Capsule())
        } else {
            Text("\(title) –")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.gray.opacity(0.10))
                .clipShape(Capsule())
        }
    }

    @ViewBuilder
    private func reviewDestination(for route: MovieRatingReviewRoute) -> some View {
        if let rating = MovieRatingReviewPresentation.rating(for: route, in: movie.ratings),
           let comment = MovieRatingReviewPresentation.comment(for: rating) {
            MovieRatingReviewReaderView(
                movie: movie,
                rating: rating,
                comment: comment,
                member: MemberAvatarResolver.member(for: rating, in: userStore.users),
                groupId: userStore.currentGroupId,
                isCurrentUser: MovieRatingPresentation.belongsToCurrentUser(
                    rating,
                    selectedUserID: userStore.selectedUser?.id,
                    selectedUserName: userStore.selectedUser?.name,
                    ratings: movie.ratings, members: userStore.users
                ),
                tintColor: displaySettings.tintColor
            )
            .navigationTransition(
                .zoom(sourceID: route.ratingID, in: reviewTransitionNamespace)
            )
        } else {
            ContentUnavailableView(
                "Rezension nicht verfügbar",
                systemImage: "quote.bubble",
                description: Text("Die Bewertung wurde zwischenzeitlich geändert oder entfernt.")
            )
        }
    }
}

#Preview {
    MovieRatingsSheetView(
        movie: .constant(
            Movie(
                title: "Inception",
                year: "2010",
                tmdbRating: 8.8,
                ratings: [
                    Rating(
                        reviewerId: UUID(),
                        reviewerName: "Marc",
                        scores: [.action: 3, .suspense: 3, .emotion: 2],
                        comment: "Mega Film.",
                        fazitScore: 9
                    ),
                    Rating(
                        reviewerId: UUID(),
                        reviewerName: "Claudia",
                        scores: [.action: 2, .suspense: 3, .emotion: 3],
                        comment: "Sehr spannend.",
                        fazitScore: 8
                    )
                ],
                posterPath: nil,
                tmdbId: 27205
            )
        ),
        draftEditor: RatingDraftEditor()
    ) {
        // no-op
    }
    .environmentObject(UserStore())
    .environmentObject(DisplaySettings())
}
