import XCTest

final class BackupManagerUITests: XCTestCase {
    private let screens = ["overview", "session", "disks", "photos", "rescue", "settings"]

    override func setUp() {
        continueAfterFailure = false
    }

    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-sample"]
        app.launch()
        return app
    }

    /// Finds an element of any type by its accessibility identifier.
    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func open(_ app: XCUIApplication, _ name: String) {
        let tab = element(app, "tab-\(name)")
        XCTAssertTrue(tab.waitForExistence(timeout: 5), "tab-\(name) missing")
        tab.tap()
        XCTAssertTrue(element(app, "screen-\(name)").waitForExistence(timeout: 5), "screen-\(name) missing")
    }

    func testTabs() {
        let app = launch()
        for name in screens { open(app, name) }
    }

    func testShots() {
        let app = launch()
        for (i, name) in screens.enumerated() {
            open(app, name)
            // Only the app's own window: never the rest of the screen.
            #if os(macOS)
            let shot = app.windows.firstMatch.screenshot()
            #else
            let shot = XCUIScreen.main.screenshot()
            #endif
            let label = String(format: "%02d-%@", i + 1, name)
            let attachment = XCTAttachment(screenshot: shot)
            attachment.name = label
            attachment.lifetime = .keepAlways
            add(attachment)
            if let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"], !dir.isEmpty {
                let url = URL(fileURLWithPath: dir, isDirectory: true)
                try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
                try? shot.pngRepresentation.write(to: url.appendingPathComponent(label + ".png"))
            }
        }
    }
}
