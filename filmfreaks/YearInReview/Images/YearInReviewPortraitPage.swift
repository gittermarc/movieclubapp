import Foundation

/// A one-use handoff between adjacent views of the same role. The request
/// key includes role, person, supporting films and pixel size. Never carry
/// paths, permissions, missing results, task IDs or errors across a change.
nonisolated struct YearInReviewPortraitPage {
    typealias Request = YearInReviewImageRequest
    let context: YearInReviewImageContext
    let bitmaps: [Request: PreparedImageBitmap]

    init?(context: YearInReviewImageContext, scene: YearInReviewImageScene,
          results: [Request: YearInReviewImageState]) {
        guard context.perspective == .personal, context.memberID != nil else { return nil }
        var pictures: [Request: PreparedImageBitmap] = [:]
        for request in scene.requests where request.role != nil && request.personID != nil {
            if case .ready(let bitmap)? = results[request] { pictures[request] = bitmap }
            if pictures.count == 3 { break }
        }
        guard !pictures.isEmpty else { return nil }
        self.context = context
        bitmaps = pictures
    }
}
