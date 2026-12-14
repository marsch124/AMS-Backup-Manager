import XCTest
@testable import BackupCore

final class StepHelpTests: XCTestCase {
    /// Every step of a full session gets at least three lines of help, named for its own disk.
    func testEveryStepHasHelp() {
        var lib = Library.starter()
        for i in lib.copies.indices { lib.copies[i].setUp = true }
        let steps = Rules.sessionSteps(lib, now: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertFalse(steps.isEmpty)
        for step in steps {
            let help = StepHelpRules.help(for: step, in: lib)
            XCTAssertGreaterThanOrEqual(help.lines.count, 3, step.id)
        }
        let plug = steps.first { $0.id.hasPrefix("plug-") && $0.title.contains("Swap disk A") }!
        XCTAssertTrue(StepHelpRules.help(for: plug, in: lib).lines[0].contains("Swap disk A"))
    }
}
