import XCTest

final class BackupManagerUITests: XCTestCase {
    private let screens = ["overview", "session", "rescue", "disks", "photos", "box", "settings"]
    /// On iPhone and iPad these live under the More tab. Photos (0.7) opens from its row on Copies.
    private let underMore: Set<String> = ["disks", "box", "settings"]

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
        if name == "photos" {
            open(app, "disks")
            let row = element(app, "disk-card-photos")
            XCTAssertTrue(row.waitForExistence(timeout: 5), "Photos row missing on Copies")
            row.tap()
            XCTAssertTrue(element(app, "screen-photos").waitForExistence(timeout: 5), "screen-photos missing")
            return
        }
        #if !os(macOS)
        if underMore.contains(name) {
            let more = element(app, "tab-more")
            XCTAssertTrue(more.waitForExistence(timeout: 5), "tab-more missing")
            more.tap()
            XCTAssertTrue(element(app, "screen-more").waitForExistence(timeout: 5), "screen-more missing")
        }
        #endif
        let tab = element(app, "tab-\(name)")
        XCTAssertTrue(tab.waitForExistence(timeout: 5), "tab-\(name) missing")
        tab.tap()
        XCTAssertTrue(element(app, "screen-\(name)").waitForExistence(timeout: 5), "screen-\(name) missing")
    }

    /// The core path: the first page shows the headline, a copy opens its dial, and the main button leads to the session.
    /// Practice round: starts from Settings, ticks a task, ends; the bar is gone afterwards.
    func testPractice() {
        let app = launch()
        open(app, "settings")
        let start = element(app, "practice-start")
        XCTAssertTrue(start.waitForExistence(timeout: 5), "practice-start missing")
        start.tap()
        XCTAssertTrue(element(app, "practice-bar").waitForExistence(timeout: 5), "practice-bar missing")
        open(app, "session")
        let begin = element(app, "session-start")
        XCTAssertTrue(begin.waitForExistence(timeout: 5), "session-start missing in practice")
        begin.tap()
        if !element(app, "practice-task-session").exists { element(app, "practice-list-word").tap() }
        XCTAssertTrue(element(app, "practice-tick-session").waitForExistence(timeout: 5), "the session line did not tick")
        let end = element(app, "practice-end-word")
        XCTAssertTrue(end.waitForExistence(timeout: 5), "End practice missing")
        end.tap()
        XCTAssertFalse(element(app, "practice-bar").waitForExistence(timeout: 2), "practice-bar still there")
        XCTAssertTrue(element(app, "ready-line").waitForExistence(timeout: 5), "no \"You're ready\" card after End")
    }

    /// 0.7 screens, found by their identifiers: the loss line, Away, Before a trip, the Photos row, the internet start, the questions.
    func testSevenScreens() {
        let app = launch()
        XCTAssertTrue(element(app, "overview-loss-line").waitForExistence(timeout: 10), "If the Mac died now line missing")
        element(app, "today-away").tap()
        XCTAssertTrue(element(app, "away-switch").waitForExistence(timeout: 5), "Away page missing")
        element(app, "away-cancel").tap()
        element(app, "today-trip").tap()
        XCTAssertTrue(element(app, "screen-trip").waitForExistence(timeout: 5), "Before a trip missing")
        element(app, "trip-done").tap()
        open(app, "photos")
        app.terminate()

        let gap = XCUIApplication()
        gap.launchArguments = ["-sample", "-gap"]
        gap.launch()
        let net = element(gap, "copy-tile-internet")
        XCTAssertTrue(net.waitForExistence(timeout: 10), "internet tile missing")
        net.tap()
        XCTAssertTrue(element(gap, "screen-internet-start").waitForExistence(timeout: 5), "internet start missing")
        gap.terminate()

        let q = XCUIApplication()
        q.launchArguments = ["-sample", "-screen", "session", "-sheet", "questions"]
        q.launch()
        XCTAssertTrue(element(q, "screen-questions").waitForExistence(timeout: 10), "questions sheet missing")
    }

    func testCorePath() {
        let app = launch()
        XCTAssertTrue(element(app, "overview-headline").waitForExistence(timeout: 5))
        let tile = element(app, "copy-tile-clone")
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        XCTAssertTrue(element(app, "copy-detail-dial").waitForExistence(timeout: 5))
        element(app, "copy-detail-done").tap()
        let start = element(app, "overview-start-session")
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        XCTAssertTrue(element(app, "screen-session").waitForExistence(timeout: 5))
    }

    /// The guide's picture of a copy's dial (sheet opened from the clone tile).
    func testGuideCopyShot() {
        let app = launch()
        let tile = element(app, "copy-tile-clone")
        XCTAssertTrue(tile.waitForExistence(timeout: 5))
        tile.tap()
        XCTAssertTrue(element(app, "copy-detail-dial").waitForExistence(timeout: 5))
        sleep(2)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = "guide-copy"
        attachment.lifetime = .keepAlways
        add(attachment)
        if let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"], !dir.isEmpty {
            let url = URL(fileURLWithPath: dir, isDirectory: true)
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            try? shot.pngRepresentation.write(to: url.appendingPathComponent("guide-copy.png"))
        }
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
