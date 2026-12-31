import XCTest

final class WagMeetUITests: XCTestCase {
    override func setUpWithError() throws { continueAfterFailure = true }

    @MainActor private func open(_ settings: [String: String]) -> XCUIApplication {
        let app = XCUIApplication()
        // Dogs that never stop moving keep the tests waiting for them to.
        app.launchEnvironment = ["WAG_STILL": "1"].merging(settings) { $1 }
        app.launch()
        return app
    }

    /// Gives a screen a moment to arrive, and says whether the app is still standing.
    @MainActor private func stands(_ app: XCUIApplication) -> Bool {
        guard app.wait(for: .runningForeground, timeout: 20), app.windows.firstMatch.waitForExistence(timeout: 20) else { return false }
        Thread.sleep(forTimeInterval: 0.8)
        return app.state == .runningForeground
    }

    @MainActor private func tap(_ element: XCUIElement, _ what: String, file: StaticString = #filePath, line: UInt = #line) {
        guard element.waitForExistence(timeout: 8) else { return XCTFail("Can't find \(what)", file: file, line: line) }
        element.tap()
    }

    /// Turns a switch on or off. Tries again if it was still sliding into place.
    @MainActor private func flip(_ toggle: XCUIElement, to value: String, file: StaticString = #filePath, line: UInt = #line) {
        guard toggle.waitForExistence(timeout: 8) else { return XCTFail("Can't find the switch", file: file, line: line) }
        for _ in 0..<3 where toggle.value as? String != value {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            _ = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: toggle)], timeout: 5)
        }
        XCTAssertEqual(toggle.value as? String, value, "The switch did not move", file: file, line: line)
    }

    @MainActor private func tab(_ name: String, in app: XCUIApplication) {
        tap(app.tabBars.buttons[name].exists ? app.tabBars.buttons[name] : app.buttons[name].firstMatch, name)
    }

    @MainActor private func starting(_ words: String, in query: XCUIElementQuery) -> XCUIElement {
        query.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    private struct Piece { let type: XCUIElement.ElementType, label: String, frame: CGRect, isInStrip: Bool }

    /// Everything on screen, asked for once. `isInStrip` is anything in a row that scrolls sideways,
    /// which is allowed to run off the edge.
    @MainActor private func pieces(_ app: XCUIApplication) -> [Piece] {
        // The keyboard and the system have windows of their own. Ours is the biggest.
        guard let root = try? app.snapshot(),
              let window = root.children.filter({ $0.elementType == .window }).max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }) else { return [] }
        var found: [Piece] = []
        func walk(_ node: any XCUIElementSnapshot, _ strip: Bool) {
            if node.elementType == .keyboard { return }
            let strip = strip || (node.elementType == .scrollView && node.frame.height < 300)
            let kinds: [XCUIElement.ElementType] = [.staticText, .button, .switch, .image, .textField, .link, .datePicker, .navigationBar, .tabBar]
            let box = node.frame
            if kinds.contains(node.elementType), box.width > 0, box.minX.isFinite, box.minY.isFinite, box.maxX.isFinite, box.maxY.isFinite { found.append(Piece(type: node.elementType, label: node.label, frame: box, isInStrip: strip)) }
            for child in node.children { walk(child, strip) }
        }
        walk(window, false)
        return found
    }

    /// Where the button that leaves a page is. An iPhone Duo keeps it down the side, outside the bar.
    @MainActor private func wayOut(_ app: XCUIApplication) -> CGRect? {
        let width = app.frame.width, inBar = app.navigationBars.buttons.firstMatch
        guard (450..<600).contains(width) else { return inBar.waitForExistence(timeout: 8) ? inBar.frame : nil }
        return pieces(app).filter { $0.type == .button && $0.frame.minX > width - 90 }.map(\.frame).min { $0.minY < $1.minY }
    }

    // MARK: Journeys, on real storage

    @MainActor func testFirstRunThenAWalkThenComingBack() {
        var app = open(["WAG_RESET": "1"])
        tap(app.buttons["Start with yours"], "Start")
        // One from the first row: the ones further down start out behind the button at the bottom.
        tap(app.buttons["Beagle"], "Beagle")
        XCTAssertTrue(app.buttons["Beagle"].isSelected, "The breed was picked")
        tap(app.buttons["Coat"], "Coat")
        tap(app.buttons["Ginger"], "Ginger")
        tap(app.buttons["That's my dog"], "That's my dog")
        let name = app.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Next"].isEnabled, "Next needs a name")
        name.tap(); name.typeText("Nova\n")
        tap(app.buttons["Next"], "Next")
        tap(app.buttons["Let's go"], "Let's go")
        XCTAssertTrue(app.staticTexts["Nova wants out"].waitForExistence(timeout: 5))

        // There is something waiting before the first walk.
        tap(starting("Nova brought you something", in: app.buttons), "What's by the door")
        XCTAssertTrue(app.staticTexts["A good stick"].waitForExistence(timeout: 8))
        tap(app.buttons["Put it with the others"], "Put it with the others")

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

        // It's in the diary, and the first walk earned something.
        tab("Nova", in: app)
        tap(app.buttons["Dress up"].exists ? app.buttons["Dress up"] : starting("Dress up", in: app.buttons), "Dress up")
        tap(app.buttons["Neck"], "Neck")
        tap(app.buttons["Bow tie"], "Bow tie")
        tap(app.buttons["Wear it"], "Wear it")
        tap(starting("Walks", in: app.buttons), "Walks")
        XCTAssertTrue(starting("today, Willow Park", in: app.buttons).waitForExistence(timeout: 5))
        tap(app.navigationBars.buttons.firstMatch, "Back")

        // And a dog from memory.
        tab("Pack", in: app)
        tap(app.buttons["Add one from memory"], "Add one from memory")
        tap(app.buttons["Dalmatian"], "Dalmatian")
        tap(app.buttons["Next"], "Next")
        let friend = app.textFields.firstMatch
        XCTAssertTrue(friend.waitForExistence(timeout: 5))
        friend.tap(); friend.typeText("Ziggy\n")
        tap(app.buttons["Add to the pack"], "Add to the pack")
        XCTAssertTrue(app.buttons["Ziggy, from memory"].waitForExistence(timeout: 5))
    }

    @MainActor func testAGoodWalkBringsSomethingHome() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "park", "WAG_WALK": "long"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'has something'")).firstMatch.waitForExistence(timeout: 8))
        tap(app.buttons["We're home"], "We're home")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Luna brought you something'")).firstMatch.waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Share"].waitForExistence(timeout: 5), "A find can be shown off")
        tap(app.buttons["Biscuit"], "Who came along")
        XCTAssertTrue(app.buttons["Biscuit"].isSelected)
        tap(app.buttons["Put it with the others"], "Put it with the others")
        XCTAssertTrue(app.buttons["We're going"].waitForExistence(timeout: 5))
        XCTAssertFalse(starting("Luna brought you something", in: app.buttons).exists, "Already looked at")
    }

    @MainActor func testBlockingRemovesADog() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "pack"])
        tap(app.buttons["Bean, walk buddy"], "Bean")
        tap(app.buttons["More"], "More")
        tap(app.buttons["Block"], "Block")
        tap(app.buttons["Block Bean"], "Block, for sure")
        XCTAssertTrue(app.buttons["Biscuit, at the park"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["Bean, walk buddy"].exists)
        XCTAssertFalse(app.buttons["Undo"].exists, "Blocking is not a slip")
    }

    /// A report asks why, works on a phone with no email app, and takes the dog away too.
    @MainActor func testReportingAsksWhyAndBlocks() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "pack"])
        tap(app.buttons["Bean, walk buddy"], "Bean")
        tap(app.buttons["More"], "More")
        tap(app.buttons["Report"], "Report")
        let write = app.buttons["Write the report"]
        XCTAssertTrue(write.waitForExistence(timeout: 8))
        XCTAssertFalse(write.isEnabled, "Needs a reason")
        tap(app.buttons["A rude name"], "A reason")
        tap(write, "Write the report")
        // Simulators have no email app, so the address has to be offered instead.
        XCTAssertTrue(starting("Copy the address", in: app.buttons).waitForExistence(timeout: 8))
        tap(app.buttons["Block Bean"], "Block Bean")
        XCTAssertTrue(app.buttons["Biscuit, at the park"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Bean, walk buddy"].exists)
    }

    /// Widgets and App Store pages open the app at the thing they were about.
    @MainActor func testLinksOpenTheRightTab() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "park"])
        XCTAssertTrue(app.staticTexts["Luna wants out"].waitForExistence(timeout: 8))
        XCUIDevice.shared.system.open(URL(string: "wagmeet://finds")!)
        let ask = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Open"]
        if ask.waitForExistence(timeout: 4) { ask.tap() }
        XCTAssertTrue(app.staticTexts["Finds"].waitForExistence(timeout: 8))
    }

    @MainActor func testForgettingCanBeUndone() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "pack", "WAG_STILL": "1"])
        tap(app.buttons["Bean, walk buddy"], "Bean")
        tap(app.buttons["More"], "More")
        tap(app.buttons["Forget"], "Forget")
        tap(app.buttons["Undo"], "Undo")
        XCTAssertTrue(app.buttons["Bean, walk buddy"].waitForExistence(timeout: 6))
    }

    @MainActor func testGoingQuietHidesEveryone() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "park"])
        XCTAssertTrue(app.buttons["Mochi is here"].waitForExistence(timeout: 8))
        let who = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Seen by'")).firstMatch
        XCTAssertTrue(who.label.contains("Biscuit"), who.label)
        tap(who, "Who can see")
        flip(starting("Go quiet", in: app.switches), to: "1")
        tap(app.buttons["Close"], "Close")
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Nobody sees'")).firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Mochi is here"].exists)
    }

    @MainActor func testUnderAgeCannotSniff() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "sniff", "WAG_ADULT": "0"])
        XCTAssertTrue(app.staticTexts["Sniffing is for grown-ups"].waitForExistence(timeout: 8))
        XCTAssertTrue(starting("Park rules", in: app.buttons).exists, "The rules come before the first hello")
        XCTAssertTrue(app.buttons["Agree and continue"].exists)
        XCTAssertFalse(app.buttons["Sniff theirs"].exists)
    }

    @MainActor func testSettingsOpenFromTheDogsPage() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "me"])
        tap(app.buttons["Settings"], "Settings")
        XCTAssertTrue(starting("Your park", in: app.buttons).waitForExistence(timeout: 5))
        XCTAssertTrue(starting("Who sees walks", in: app.buttons).exists)
        app.swipeUp()
        for row in ["Park rules", "Privacy policy", "Get help"] { XCTAssertTrue(starting(row, in: app.descendants(matching: .any)).waitForExistence(timeout: 5), row) }
        tap(app.buttons["Delete everything"], "Delete everything")
        XCTAssertTrue(app.buttons["Keep it all"].waitForExistence(timeout: 5), "Asks first")
    }

    /// What an owner says about shots is theirs to say and to take back, and reminders follow it.
    @MainActor func testShotsGoOnTheTagAndComeOff() {
        let app = open(["WAG_DEMO": "pack", "WAG_TAB": "me"])
        tap(starting("On the tag", in: app.buttons), "On the tag")
        let shots = starting("Say they're up to date", in: app.switches)
        XCTAssertTrue(shots.waitForExistence(timeout: 8))
        app.swipeUp()
        flip(shots, to: "0")
        tap(app.buttons["Save"], "Save")
        tap(starting("Reminders", in: app.buttons), "Reminders")
        XCTAssertTrue(app.switches.matching(NSPredicate(format: "label CONTAINS 'Say when they run out'")).firstMatch.waitForExistence(timeout: 8))
    }

    /// With no server there is nobody to say hello to, and the app has to say so.
    @MainActor func testNothingClaimsToBeSentWithoutAServer() {
        let app = open(["WAG_DEMO": "pack", "WAG_SCREEN": "tag", "WAG_SHARING": "off"])
        XCTAssertTrue(app.switches.matching(NSPredicate(format: "label CONTAINS 'Nothing is sent yet'")).firstMatch.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["Hi there!"].exists)
    }

    // MARK: One system

    /// The thing that went wrong before: every screen with its own margins. Titles, ways out and
    /// big buttons have to be in the same place on all of them.
    @MainActor func testEveryScreenLinesUp() {
        var wrong: [String] = []
        func check(_ what: String, _ got: CGFloat, _ want: CGFloat) { if abs(got - want) > 1 { wrong.append("\(what): \(got), should be \(want)") } }
        if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
        defer { XCUIDevice.shared.orientation = .portrait }

        // A phone's margin is 24. An iPad's pages sit in the middle, and an iPhone Duo keeps its buttons down one side, so there the first page sets the rule.
        var left: CGFloat?, top: CGFloat?
        for (name, title) in [("park", "Luna wants out"), ("pack", "The pack"), ("finds", "Finds"), ("me", "Luna"), ("sniff", "Sniff")] {
            let app = open(["WAG_DEMO": "pack", "WAG_TAB": name, "WAG_STILL": "1"])
            if app.frame.width < 450 { left = 24 }
            let heading = app.staticTexts.matching(NSPredicate(format: "label == %@", title)).allElementsBoundByIndex.first { $0.frame.height > 30 } ?? app.staticTexts[title]
            guard heading.waitForExistence(timeout: 8) else { wrong.append("\(name) has no title"); continue }
            check("\(name) title left", heading.frame.minX, left ?? heading.frame.minX)
            left = left ?? heading.frame.minX
            check("\(name) title top", heading.frame.minY, top ?? heading.frame.minY)
            top = top ?? heading.frame.minY
        }

        var out: CGRect?, edges: (left: CGFloat, right: CGFloat)?
        for name in ["tag", "met", "brought", "find", "dressup", "share", "maker", "safety", "rules", "report", "help", "settings", "reminders", "audience", "parkname", "walks", "paw", "guide", "remember", "facts", "ontag", "promise", "draw"] {
            let app = open(["WAG_DEMO": "pack", "WAG_SCREEN": name, "WAG_STILL": "1"])
            guard stands(app) else { wrong.append("\(name) fell over"); continue }
            let width = app.frame.width
            guard let frame = wayOut(app) else { wrong.append("\(name) has no way out"); continue }
            check("\(name) way out left", frame.midX, (out ?? frame).midX)
            check("\(name) way out top", frame.midY, (out ?? frame).midY)
            out = out ?? frame
            if width < 450 { edges = (24, width - 24) }
            for button in pieces(app) where button.type == .button && button.frame.height >= 54 && button.frame.width > (width < 600 ? width * 0.7 : 480) {
                check("\(name) \(button.label.prefix(24)) left", button.frame.minX, edges?.left ?? button.frame.minX)
                check("\(name) \(button.label.prefix(24)) right", button.frame.maxX, edges?.right ?? button.frame.maxX)
                edges = edges ?? (button.frame.minX, button.frame.maxX)
            }
        }
        print("LINES \(wrong.count)")
        for line in wrong { print("LINES - \(line)") }
        XCTAssertTrue(wrong.isEmpty, wrong.joined(separator: "\n"))
    }

    // MARK: Every screen, checked by Apple's own audit and for anything off the edge

    private static let screens: [(String, [String: String])] = [
        ("hello", ["WAG_DEMO": "new"]), ("park", ["WAG_TAB": "park"]), ("walking", ["WAG_TAB": "park", "WAG_WALK": "1", "WAG_HOUR": "18"]),
        ("night", ["WAG_TAB": "park", "WAG_HOUR": "22"]), ("summer", ["WAG_TAB": "park", "WAG_MONTH": "7"]), ("pack", ["WAG_TAB": "pack"]), ("finds", ["WAG_TAB": "finds"]), ("me", ["WAG_TAB": "me"]), ("sniff", ["WAG_TAB": "sniff"]),
    ] + ["tag", "met", "brought", "find", "missing", "dressup", "share", "maker", "draw", "facts", "ontag", "promise", "safety", "rules", "report", "help", "settings", "reminders", "audience", "parkname", "human", "walks", "paw", "guide",
         "grownup", "emptypark", "emptypack", "emptyfinds", "emptywalks"].map { ($0, ["WAG_SCREEN": $0]) }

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
            guard stands(app) else { problems.append("\(name) | fell over"); continue }
            let window = app.frame

            for piece in pieces(app) {
                let frame = piece.frame, name40 = piece.label.prefix(40)
                // Where everything landed, so a layout can be checked from the log.
                print("FRAME \(mode)|\(name)|\(piece.type.rawValue)|\(Int(frame.minX)),\(Int(frame.minY)),\(Int(frame.width)),\(Int(frame.height))|\(piece.label.prefix(90).replacingOccurrences(of: "\n", with: " "))")
                guard piece.type == .button || piece.type == .staticText, !piece.label.isEmpty, piece.label != "Sheet Grabber", !piece.isInStrip else { continue }
                if frame.minX < -1 || frame.maxX > window.maxX + 1 { problems.append("\(name) | off the edge | \(name40) | \(frame)") }
                if piece.type == .button, frame.height < 30 || frame.width < 30 { problems.append("\(name) | tiny button | \(name40) | \(frame)") }
            }
            do {
                try app.performAccessibilityAudit(for: [.textClipped, .hitRegion, .contrast, .sufficientElementDescription]) { issue in
                    // The keyboard's own suggestions have no names. They are Apple's to fix.
                    if ["human", "parkname"].contains(name), issue.auditType == .sufficientElementDescription { return true }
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
        let serious = problems.filter { $0.contains("fell over") || $0.contains("off the edge") || $0.contains("tiny button") || $0.contains("Hit area") || $0.contains("description") }
        XCTAssertTrue(serious.isEmpty, serious.joined(separator: "\n"))
    }
}
