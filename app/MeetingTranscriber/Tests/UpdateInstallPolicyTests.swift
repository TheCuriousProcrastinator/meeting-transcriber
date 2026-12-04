#if !APPSTORE
@testable import MeetingTranscriber
import XCTest

final class UpdateInstallPolicyTests: XCTestCase {
    func testOnlyCompletelyIdleWorkCanInstall() {
        for mask in 0..<16 {
            XCTAssertEqual(UpdateInstallPolicy.canInstall(
                recording: mask & 1 != 0,
                processing: mask & 2 != 0,
                pending: mask & 4 != 0,
                naming: mask & 8 != 0
            ), mask == 0)
        }
    }
}
#endif
