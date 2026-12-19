import XCTest

/// Opens each tab and saves a screenshot. Used by .github/workflows/ios-preview.yml.
final class PreviewScreenshots: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureTabs() throws {
        let app = XCUIApplication()
        app.launch()

        // First launch asks for notification permission; the alert belongs to the system, not the app.
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons["Allow"]
        if allow.waitForExistence(timeout: 20) { allow.tap() }

        for (index, tab) in ["Today", "Gallery", "Progress", "Settings"].enumerated() {
            let button = app.tabBars.buttons[tab]
            XCTAssertTrue(button.waitForExistence(timeout: 20), "Tab \(tab) not found")
            button.tap()
            // Let the transition and async content settle.
            Thread.sleep(forTimeInterval: 2)
            XCTAssertEqual(app.state, .runningForeground, "App stopped running on \(tab)")
            try save(app.screenshot(), name: "\(index + 1)-\(tab)")
        }
    }

    @MainActor
    private func save(_ screenshot: XCUIScreenshot, name: String) throws {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)

        // Set by CI (as TEST_RUNNER_SCREENSHOT_DIR) to also write plain PNG files.
        if let dir = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"] {
            let url = URL(fileURLWithPath: dir).appendingPathComponent("\(name).png")
            try screenshot.pngRepresentation.write(to: url)
        }
    }
}
