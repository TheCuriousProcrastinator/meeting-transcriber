@testable import MeetingTranscriber
import XCTest

final class LiveWatchSettingsTests: XCTestCase {
    @MainActor
    func testFaceTimeToggleRefreshesExistingDetector() throws {
        let suite = "LiveWatch-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings = AppSettings(defaults: defaults)
        settings.watchFaceTime = false

        let detectors = WatchingController.defaultDetectors(settings: settings)
        let microphone = try XCTUnwrap(
            detectors.compactMap { $0 as? MicInputDetector }.first
        )
        let composite = CompositeMeetingDetector([microphone])

        microphone.windowListProvider = { [] }
        microphone.processProvider = {
            [.init(bundleID: "com.apple.avconferenced",
                   pid: 4321, isRunningInput: true)]
        }

        XCTAssertNil(composite.checkOnce())

        settings.watchFaceTime = true
        composite.refreshConfiguration()
        XCTAssertNil(composite.checkOnce())

        composite.refreshConfiguration()
        let meeting = try XCTUnwrap(composite.checkOnce())
        XCTAssertEqual(meeting.pattern.appName, "FaceTime")

        settings.watchFaceTime = false
        XCTAssertTrue(composite.isMeetingActive(meeting))

        composite.refreshConfiguration()
        XCTAssertNil(composite.checkOnce())
        XCTAssertFalse(composite.isMeetingActive(meeting))
    }

    @MainActor
    func testTeamsToggleRefreshesExistingDetector() throws {
        let suite = "LiveWatch-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        let settings = AppSettings(defaults: defaults)
        settings.watchTeams = false

        let detectors = WatchingController.defaultDetectors(settings: settings)
        let assertions = try XCTUnwrap(
            detectors.compactMap { $0 as? PowerAssertionDetector }.first
        )

        assertions.windowListProvider = { [] }
        assertions.assertionProvider = {
            [4321: [[
                "Process Name": "MSTeams",
                "AssertName": "Microsoft Teams Call in progress",
                "AssertType": "PreventUserIdleDisplaySleep"
            ]]]
        }

        XCTAssertNil(assertions.checkOnce())

        settings.watchTeams = true
        assertions.refreshConfiguration()
        XCTAssertNil(assertions.checkOnce())
        assertions.refreshConfiguration()

        let meeting = try XCTUnwrap(assertions.checkOnce())
        XCTAssertEqual(meeting.pattern.appName, "Microsoft Teams")

        settings.watchTeams = false
        XCTAssertTrue(assertions.isMeetingActive(meeting))

        assertions.refreshConfiguration()
        XCTAssertNil(assertions.checkOnce())
    }
}
