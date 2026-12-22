import Combine
import Foundation

/// One opening in one window. The stores are the same instances used by the shell.
@MainActor
final class YearInReviewModel: ObservableObject {
    private let movies: MovieStore
    private let users: UserStore
    private let expected: MovieRatingWriteContext
    private let clock: YearInReviewClock
    private let work: YearInReviewWork
    private var observation: YearInReviewObservation?
    private var closed = false
    private var day: YearInReviewMoment.Day?
    private var index: YearInReviewIndex? {
        didSet { if index == nil { imageSession.catalog = nil } }
    }
    private var explicitYear: Int?
    private var fallbackFromYear: Int?
    private var directory: YearInReviewDirectory?
    private var requestedMember: UUID?
    private var clubCalendar: YearInReviewFilmCalendar?
    private var clubScenes: YearInReviewClubScenes?
    private var clubGeneration = UUID()
    let cardSession = YearInReviewCardSession()
    let coverPolicy: YearInReviewCoverPolicy
    private let imageSession: YearInReviewImageSession
    private(set) lazy var posterBinding = YearInReviewPosterBinding(model: self, session: imageSession)
    // Choose once per opening. The isolated host uses a reproducible first
    // layout for screenshots. Replay rotates through all three positions.
    var story = YearInReviewStoryCursor(
        solutionPosition: DataSafetyRuntime.requiresIsolation ? 1 : Int.random(in: 0..<3)
    )
    var storyCovered = false
    var storyBackgrounded = false
    @Published private(set) var generation = UUID() {
        willSet {
            story.reset()
            imageSession.invalidate()
            cardSession.discard()
        }
    }
    // Report, calendar and personal scenes are published and retired together.
    @Published private var detail: YearInReviewPersonalResult?
    private(set) var task: Task<Void, Never>?
    @Published private var phase = YearInReviewPhase.loading

    init(movies: MovieStore, users: UserStore, expected: MovieRatingWriteContext,
         clock: YearInReviewClock, work: YearInReviewWork = .local,
         imageClient: YearInReviewImageClient = .empty, coverPolicy: YearInReviewCoverPolicy = .denied) {
        self.movies = movies
        self.users = users
        self.expected = expected
        self.clock = clock
        self.work = work
        self.coverPolicy = coverPolicy
        imageSession = YearInReviewImageSession(client: imageClient)
    }

    /// Reading the gate copies array references. No list equality in the view.
    var visiblePhase: YearInReviewPhase {
        guard !closed else { return .unavailable }
        guard case .ready(let value) = phase else { return phase }
        guard let source = capture(), source.scope == value.report.scope,
              source.libraryRevision == value.report.libraryRevision else {
            story.clearPosition()
            imageSession.invalidate()
            cardSession.discard()
            return .unavailable
        }
        guard day == clock.read().day else {
            story.clearPosition()
            imageSession.invalidate()
            cardSession.discard()
            return .loading
        }
        return phase
    }

    var snapshot: YearInReviewSnapshot? {
        guard case .ready(let result) = visiblePhase else { return nil }
        return result
    }

    var perspective: YearInReviewPerspective { requestedMember == nil ? .club : .personal }

    var profile: YearInReviewProfile? {
        guard snapshot != nil, let id = observation?.profile.memberID(for: expected),
              index?.memberIDs.contains(id) == true else { return nil }
        return directory?.profile(for: id)
    }

    var personal: YearInReviewPersonalSnapshot? {
        guard let requestedMember, let detail, detail.activationID == observation?.profile.activationID,
              profile?.id == requestedMember, let club = snapshot?.report else { return nil }
        let report = detail.snapshot.report
        guard report.memberID == requestedMember, report.period == .selected,
              report.year == club.year, report.range == club.range, report.scope == club.scope,
              report.libraryRevision == club.libraryRevision else { return nil }
        return detail.snapshot
    }

    /// O(1) value access for this opening only. Never fall back to the club
    /// while a personal projection is missing, cancelled or still in flight.
    var selectedFilmCalendar: YearInReviewFilmCalendar? {
        guard !storyHidden, !cardSession.hasDraft, snapshot != nil else { return nil }
        if requestedMember == nil { return clubCalendar }
        guard personal != nil else { return nil }
        return detail?.filmCalendar
    }

    var selectedPersonalScenes: YearInReviewPersonalScenes? {
        guard !storyHidden, !cardSession.hasDraft, personal != nil else { return nil }
        return detail?.scenes
    }

    var currentCreditPage: YearInReviewCreditPage? {
        guard story.scene == .credits, !story.chaptersOpen, !storyHidden,
              !cardSession.hasDraft, personal != nil, let detail else { return nil }
        return YearInReviewCreditPage(detail.credits, position: story.creditPosition)
    }

    var selectedClubScenes: YearInReviewClubScenes? {
        guard requestedMember == nil, !storyHidden, !cardSession.hasDraft,
              snapshot != nil else { return nil }
        return clubScenes
    }

    func start() {
        guard !closed else { return }
        guard observation == nil else {
            refreshTime()
            return
        }
        observation = YearInReviewObservation(movies: movies, users: users, profileChanged: { [weak self] in
            self?.returnToClub()
        }, readInterrupted: { [weak self] in
            guard let self, !self.closed else { return }
            self.story.reset()
            self.imageSession.invalidate()
            if self.cardSession.hasDraft {
                self.leaveCardTarget()
            } else {
                self.objectWillChange.send()
            }
        }) { [weak self] in
            self?.schedule()
        }
        schedule()
    }

    func close() {
        guard !closed else { return }
        closed = true
        clubCalendar = nil
        clubScenes = nil
        clubGeneration = UUID()
        requestedMember = nil
        detail = nil
        directory = nil
        generation = UUID()
        observation = nil
        task?.cancel()
        task = nil
        index = nil
        phase = .unavailable
    }

    func refreshTime() {
        guard !closed, observation != nil else { return }
        if day != clock.read().day {
            schedule()
        } else if case .unavailable = phase, capture() != nil {
            schedule()
        } else if case .ready = phase, snapshot == nil {
            schedule()
        }
    }

    func retry() {
        guard !closed, observation != nil else { return }
        schedule()
    }

    /// Keep a ready report and its year when leaving the editor. Retire
    /// callbacks without interrupting an outstanding personal calculation.
    func leaveCardTarget() {
        cardSession.discard()
        guard !closed, case .ready = phase, requestedMember == nil || detail != nil else { return }
        let bookmark = story.retiringControls()
        generation = UUID()
        if bookmark.scene != nil { story = bookmark }
    }

    func select(year: Int) {
        guard !closed, let index, index.years[year] != nil,
              let source = capture(), source.scope == index.scope,
              source.libraryRevision == index.libraryRevision, day == clock.read().day else { return }
        explicitYear = year
        if snapshot?.report.year == year, fallbackFromYear == nil { return }
        fallbackFromYear = nil
        let resume = story.scene != nil
        schedule(reuse: index)
        if resume { story.reset(to: .opening) }
    }

    /// A menu may still hold actions from a superseded snapshot.
    func select(year: Int, generation token: UUID) {
        guard !storyHidden, token == generation, snapshot != nil else { return }
        select(year: year)
    }

    func select(perspective next: YearInReviewPerspective, generation token: UUID) {
        guard !storyHidden, token == generation, next != perspective, snapshot != nil else { return }
        let resume = story.scene != nil
        guard next == .personal else {
            returnToClub()
            if resume { story.reset(to: .opening) }
            return
        }
        guard let id = profile?.id else { return }
        requestedMember = id
        detail = nil
        generation = UUID()
        guard let job = personalJob() else {
            returnToClub()
            return
        }
        if resume { story.reset(to: .opening) }
        task = Task { @MainActor [weak self] in
            let result = await job.runWithCalendar()
            self?.publishPersonal(result, job: job)
        }
    }

    /// Called in willSet. A profile change never cancels a shared club build.
    private func returnToClub() {
        guard !closed else { return }
        if requestedMember != nil, case .ready = phase {
            task?.cancel()
            task = nil
        }
        requestedMember = nil
        detail = nil
        generation = UUID()
    }

    private func capture() -> YearInReviewSource? {
        YearInReviewSource.capture(movies: movies, users: users, expected: expected,
                                   memberActivationID: users.groupActivationID)
    }

    /// Retire first, then coalesce synchronous publications in a later actor turn.
    private func schedule(reuse: YearInReviewIndex? = nil) {
        guard !closed else { return }
        task?.cancel()
        let token = UUID()
        clubGeneration = token
        generation = token
        clubCalendar = nil
        clubScenes = nil
        detail = nil
        directory = nil
        index = reuse
        phase = .loading
        task = Task { @MainActor [weak self] in
            guard !Task.isCancelled, let job = self?.prepare(token) else { return }
            let result = await job.run()
            guard !Task.isCancelled else { return }
            self?.publish(result, job: job, token: token)
            if let personal = self?.personalJob(for: token) {
                let detail = await personal.runWithCalendar()
                self?.publishPersonal(detail, job: personal)
            }
        }
    }

    private func prepare(_ token: UUID) -> YearInReviewJob? {
        guard token == clubGeneration, !closed else { return nil }
        let moment = clock.read()
        if day != moment.day { index = nil }
        day = moment.day
        guard let source = capture() else {
            index = nil
            phase = .unavailable
            return nil
        }
        return YearInReviewJob(source: source, moment: moment, cached: index,
                               explicitYear: explicitYear, fallbackFromYear: fallbackFromYear, work: work)
    }

    private func publish(_ result: YearInReviewResult?, job: YearInReviewJob, token: UUID) {
        guard !closed, clubGeneration == token else { return }
        guard job.moment.day == clock.read().day else {
            schedule()
            return
        }
        guard let result, job.source.isCurrent(movies: movies, users: users) else {
            index = nil
            phase = .unavailable
            return
        }
        index = result.index
        clubCalendar = result.filmCalendar
        clubScenes = result.clubScenes
        directory = result.directory
        fallbackFromYear = result.snapshot.fallbackFromYear
        if fallbackFromYear != nil { explicitYear = nil }
        if fallbackFromYear != nil || result.snapshot.report.totals.filmCount == 0 { story.reset() }
        phase = .ready(result.snapshot)
    }

    private func personalJob(for token: UUID? = nil) -> YearInReviewPersonalJob? {
        guard token == nil || token == clubGeneration, let requestedMember,
              let index, let directory, let observation, let snapshot,
              profile?.id == requestedMember else { return nil }
        return YearInReviewPersonalJob(index: index, directory: directory, year: snapshot.report.year,
                                       memberID: requestedMember, activationID: observation.profile.activationID,
                                       generation: generation, work: work)
    }

    private func publishPersonal(_ result: YearInReviewPersonalResult?, job: YearInReviewPersonalJob) {
        guard !closed, !Task.isCancelled, generation == job.generation,
              observation?.profile.activationID == job.activationID, requestedMember == job.memberID else { return }
        guard day == clock.read().day else {
            schedule()
            return
        }
        guard let result, result.activationID == job.activationID, profile?.id == job.memberID,
              let report = snapshot?.report, result.snapshot.report.range == report.range,
              report.year == job.year, report.scope == job.index.scope,
              report.libraryRevision == job.index.libraryRevision else {
            phase = .unavailable
            return
        }
        if result.snapshot.report.filmCount == 0 { story.reset() }
        detail = result
    }
}

extension YearInReviewModel {
    #if DEBUG && targetEnvironment(simulator)
    var imageWorkersForTesting: [Task<Void, Never>] { imageSession.workers }
    var imageCatalogForTesting: ObjectIdentifier? { imageSession.catalog.map { ObjectIdentifier($0) } }
    #endif

    /// The users publisher retires this generation on every roster change.
    /// The caller cannot choose another opening, activation, year or profile.
    var imageAccess: YearInReviewImageAccess? {
        guard !storyHidden, !cardSession.hasDraft, let snapshot, let index, let day, let observation,
              index.scope == snapshot.report.scope, index.libraryRevision == snapshot.report.libraryRevision,
              requestedMember == nil || personal != nil else { return nil }
        let context = YearInReviewImageContext(
            generation: generation, scope: index.scope, revision: index.libraryRevision, day: day,
            year: snapshot.report.year, perspective: perspective, memberID: requestedMember,
            profileActivation: observation.profile.activationID, isolated: DataSafetyRuntime.requiresIsolation
        )
        return YearInReviewImageAccess(context: context, controlID: imageSession.controlID)
    }

    /// The first explicit request captures the still-authorized COW publication.
    /// No source, index, URL or unguarded bitmap is handed to the scene.
    func prepareImages(_ plan: YearInReviewImagePlan, access: YearInReviewImageAccess) -> UUID? {
        guard !Task.isCancelled, imageAccess == access, let index else { return nil }
        let context = access.context
        let scope = PosterImageScope(identity: context.generation.uuidString) { [weak self] in
            self?.imageAccess?.context == context
        }
        let authorized = YearInReviewImagePlan(
            current: plan.current.admitted(in: index, context: context),
            next: plan.next.admitted(in: index, context: context)
        )
        if imageSession.catalog == nil,
           !authorized.current.requests.isEmpty || !authorized.next.requests.isEmpty {
            guard let source = capture(), let catalog = source.imageCatalog(for: index) else { return nil }
            imageSession.catalog = catalog
        }
        let previous = imageSession.ticket
        let ticket = imageSession.replace(with: authorized, context: context, scope: scope) { [weak self] in
            self?.objectWillChange.send()
        }
        if previous != ticket { objectWillChange.send() }
        return ticket
    }

    func imageState(for request: YearInReviewImageRequest, in position: YearInReviewImagePlan.Position = .current,
                    ticket: UUID) -> YearInReviewImageState {
        imageSession.state(for: request, in: position, ticket: ticket)
    }

    func cancelImages(ticket: UUID) {
        guard imageSession.ticket == ticket else { return }
        invalidateImages()
        objectWillChange.send()
    }

    func invalidateImages() {
        imageSession.invalidate()
    }

    func retireCreditPage() {
        imageSession.retireCreditPage()
    }

    /// The editor has no access to the story's mounted images or download
    /// actions. Resolve just the winning film through the original catalog.
    func readCover(_ read: YearInReviewCoverRead) async throws -> PreparedImageBitmap {
        guard read.isCurrent(), let index else { throw YearInReviewPreviewError.coverUnavailable }
        if imageSession.catalog == nil {
            imageSession.catalog = capture()?.imageCatalog(for: index)
        }
        guard let catalog = imageSession.catalog else { throw YearInReviewPreviewError.coverUnavailable }
        return try await read.start(in: imageSession, catalog: catalog)
    }
}
