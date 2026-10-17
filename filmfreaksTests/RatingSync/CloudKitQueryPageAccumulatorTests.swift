import Foundation
import Testing
@testable import filmfreaks

struct CloudKitQueryPageAccumulatorTests {
    private enum Failure: Error, Equatable { case record, laterRecord }

    @Test func successfulRecordsAcrossPagesFormACompleteSnapshot() throws {
        let accumulator = CloudKitQueryPageAccumulator<Int>()
        accumulator.append(.success(1))
        accumulator.append(.success(2))
        let firstPage = try accumulator.snapshot()
        #expect(firstPage == [1, 2])
        accumulator.append(.success(3))
        let finalPage = try accumulator.snapshot()
        #expect(finalPage == [1, 2, 3])
    }

    @Test func perRecordFailureMakesSuccessfulPageCompletionNonAuthoritative() {
        let accumulator = CloudKitQueryPageAccumulator<Int>()
        accumulator.append(.success(1))
        accumulator.append(.failure(Failure.record))
        #expect(throws: Failure.record) { try accumulator.snapshot() }
    }

    @Test func partialFailureCannotBecomeAnEmptyAuthoritativeSnapshot() {
        let accumulator = CloudKitQueryPageAccumulator<Int>()
        accumulator.append(.failure(Failure.record))
        #expect(throws: Failure.record) { try accumulator.snapshot() }
    }

    @Test func laterSuccessOrFailureDoesNotEraseTheFirstRecordFailure() {
        let accumulator = CloudKitQueryPageAccumulator<Int>()
        accumulator.append(.failure(Failure.record))
        accumulator.append(.success(1))
        accumulator.append(.failure(Failure.laterRecord))
        #expect(throws: Failure.record) { try accumulator.snapshot() }
    }
}
