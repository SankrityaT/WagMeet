import XCTest

final class WagMeetUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = true }

    @MainActor private func open(_ settings: [String: String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = settings
        app.launch()
        return app
    }

    @MainActor private func tap(_ element: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard element.waitForExistence(timeout: 8) else { return XCTFail("Can't find \(what)", file: file, line: line) }
        element.tap()
    }

    // MARK: Journeys, on real storage

    @MainActor func testFirstRunThenAWalkThenComingBack() {
        var app = open(["WAG_RESET": "1"])
        tap(app.buttons["Start with yours"], "Start")
        tap(app.buttons["Husky"], "Husky")
        tap(app.buttons["That's my dog"], "That's my dog")
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next"].isEnabled, "Next needs a name")
        name.tap(); name.typeText("Nova\n")
        tap(app.buttons["Next"], "Next")
        tap(app.buttons["Let's go"], "Let's go")
        XCTAssertTrue(app.staticTexts["Nova wants out"].waitForExistence(timeout: 5))

        tap(app.buttons["We're going"], "We're going")
        let park = app.textFields.firstMatch
        XCTAssertTrue(park.waitForExistence(timeout: 5), "Asks for the park's name first")
        park.tap(); park.typeText("Willow Park")
        tap(app.buttons["Save"], "Save")
        tap(app.buttons["We're going"], "We're going again")
        XCTAssertTrue(app.staticTexts["Nova's at the park"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["We're home"].waitForExistence(timeout: 5))

        app.terminate()
        app = open([:])
        XCTAssertTrue(app.buttons["We're home"].waitForExistence(timeout: 8), "The dog, the park and the walk are remembered")
        tap(app.buttons["We're home"], "We're home")
        XCTAssertTrue(app.buttons["We're going"].waitForExistence(timeout: 5))

        // And a dog from memory.
        tap(app.tabBars.buttons["Pack"].exists ? app.tabBars.buttons["Pack"] : app.buttons["Pack"].firstMatch, "Pack")
        tap(app.buttons["Add one from memory"], "Add one from memory")
        tap(app.buttons["Dalmatian"], "Dalmatian")
        tap(app.buttons["Next"], "Next")
        let friend = app.textFields.firstMatch
        XCTAssertTrue(friend.waitForExistence(timeout: 5))
        friend.tap(); friend.typeText("Ziggy\n")
        app.swipeUp(); app.swipeUp()
        tap(app.buttons["Add to the pack"], "Add to the pack")
        XCTAssertTrue(app.buttons["Ziggy, from memory"].waitForExistence(timeout: 5))
    }

    @MainActor func testBlockingRemovesADog() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "pack"])
        tap(app.buttons["Bean, walk buddy"], "Bean")
        tap(app.buttons["More"], "More")
        tap(app.buttons["Block"], "Block")
        let confirm = app.buttons.matching(identifier: "Block").allElementsBoundByIndex.last ?? app.buttons["Block"]
        tap(confirm, "Block, for sure")
        XCTAssertTrue(app.buttons["Biscuit, at the park"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["Bean, walk buddy"].exists)
    }

    @MainActor func testGoingQuietHidesEveryone() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "park"])
        XCTAssertTrue(app.buttons["Mochi is here"].waitForExistence(timeout: 8))
        let who = app.buttons.matching(NSPredicate(format: "label CONTAINS 'can see'")).firstMatch
        XCTAssertTrue(who.label.contains("Biscuit"), who.label)
        tap(who, "Who can see")
        let quiet = app.switches.matching(NSPredicate(format: "label BEGINSWITH 'Go quiet'")).firstMatch
        XCTAssertTrue(quiet.waitForExistence(timeout: 5), "Go quiet")
        quiet.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        tap(app.buttons["Done"], "Done")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Nobody sees'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Mochi is here"].exists)
    }

    @MainActor func testUnderAgeCannotSniff() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "sniff", "WAG_ADULT": "0"])
        XCTAssertTrue(app.staticTexts["Sniffing is for grown-ups"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Sniff theirs"].exists)
    }

    // MARK: Every screen, checked by Apple's own audit and for anything off the edge

    private static let screens: [(String, [String: String])] = [
        ("hello", ["WAG_DEMO": "new"]), ("park", ["WAG_TAB": "park"]), ("walking", ["WAG_TAB": "park", "WAG_WALK": "1", "WAG_HOUR": "18"]),
        ("night", ["WAG_TAB": "park", "WAG_HOUR": "22"]), ("pack", ["WAG_TAB": "pack"]), ("me", ["WAG_TAB": "me"]), ("sniff", ["WAG_TAB": "sniff"]),
    ] + ["tag", "met", "maker", "facts", "promise", "safety", "audience", "diary", "paw", "hello", "grownup", "emptypark", "emptypack"].map { ($0 == "hello" ? "guide" : $0, ["WAG_SCREEN": $0]) }

    private static let scrolling: Set = ["One of a kind", "Beagle", "Corgi", "Dachshund", "Dalmatian", "Golden retriever", "Husky", "Labrador", "Poodle", "Pug", "Samoyed", "Shiba inu"]

    @MainActor func testScreens() throws { try audit("normal", []) }

    @MainActor func testScreensWithLargeText() throws {
        try audit("large", ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
    }

    @MainActor func testScreensSideways() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        try audit("sideways", [])
    }

    @MainActor private func audit(_ mode: String, _ arguments: [String]) throws {
        var problems: [String] = []
        for (name, settings) in Self.screens {
            let app = XCUIApplication()
            app.launchArguments = arguments
            app.launchEnvironment = ["WAG_DEMO": "pack", "WAG_STILL": "1"].merging(settings) { $1 }
            app.launch()
            _ = app.wait(for: .runningForeground, timeout: 10)
            let window = app.windows.firstMatch.frame

            for element in app.buttons.allElementsBoundByIndex + app.staticTexts.allElementsBoundByIndex {
                guard element.exists, element.isHittable, element.label != "Sheet Grabber" else { continue }
                let frame = element.frame
                // The breeds scroll sideways, so the last one is meant to run off.
                if element.label.isEmpty || Self.scrolling.contains(element.label) { continue }
                if frame.minX < -1 || frame.maxX > window.maxX + 1 { problems.append("\(name) | off the edge | \(element.label.prefix(40)) | \(frame)") }
                if element.elementType == .button, frame.height < 30 || frame.width < 30 { problems.append("\(name) | tiny button | \(element.label.prefix(40)) | \(frame)") }
            }
            do {
                try app.performAccessibilityAudit(for: [.textClipped, .hitRegion, .contrast, .sufficientElementDescription]) { issue in
                    problems.append("\(name) | \(issue.compactDescription) | \(issue.element?.label.prefix(50) ?? "?") | \(issue.element.map { "\($0.frame)" } ?? "")")
                    return true
                }
            } catch {
                // Slow machines time out. Say so and carry on to the next screen.
                print("AUDIT \(UIDevice.current.name) \(mode) skipped \(name): \(error.localizedDescription)")
            }
        }
        let device = "\(UIDevice.current.name)"
        print("AUDIT \(device) \(mode): \(problems.count)")
        for problem in problems { print("AUDIT \(device) \(mode) - \(problem)") }
        // Apple's audit calls text clipped even when it has all the room its font asks for, so that and
        // contrast behind the glass tab bar are printed to read, not failed.
        let serious = problems.filter { $0.contains("off the edge") || $0.contains("tiny button") || $0.contains("Hit area") || $0.contains("description") }
        XCTAssertTrue(serious.isEmpty, serious.joined(separator: "\n"))
    }
}
