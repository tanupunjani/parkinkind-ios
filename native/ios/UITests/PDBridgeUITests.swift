import XCTest

final class PDBridgeUITests: XCTestCase {
    private var app: XCUIApplication!
    private var uiTestRunID = UUID()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = launchApp()
        let start = app.buttons["welcome.getStarted"]
        if start.waitForExistence(timeout: 2) { start.tap() }
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 15))
        attachScreen("home")
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
    }

    func testWelcomeAppearsOnlyUntilStarted() throws {
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.welcomeCompleted.v1", "NO"])
        let start = app.buttons["welcome.getStarted"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Welcome to ParkinKind"].exists)
        XCTAssertTrue(app.staticTexts["Your journey. Your pace."].exists)
        attachScreen("welcome-first-launch")
        start.tap()
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        attachScreen("welcome-returning-user-home")
        app.terminate()
        app = launchApp()
        XCTAssertFalse(app.buttons["welcome.getStarted"].exists)
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["tab.Home"].isSelected)
    }

    func testApprovedHybridDesignScreens() throws {
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.welcomeCompleted.v1", "NO", "-pdbridge.comfortMode", "NO"])
        XCTAssertTrue(app.buttons["welcome.getStarted"].waitForExistence(timeout: 5))
        attachScreen("hybrid-welcome")
        app.buttons["welcome.getStarted"].tap()
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        attachScreen("hybrid-home")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "tab.")).count, 4)
        for tab in ["Home", "Track", "Insights", "Visits"] {
            XCTAssertTrue(app.buttons["tab.\(tab)"].exists, "Missing approved destination \(tab)")
        }
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
        attachScreen("hybrid-track")
        app.buttons["home.quick.tremor"].tap()
        openHistory()
        XCTAssertTrue(app.staticTexts["Fictional tremor test event."].waitForExistence(timeout: 5))
        attachScreen("hybrid-history")
        let include = app.switches.matching(NSPredicate(
            format: "identifier CONTAINS 'history.includeInAppointment'"
        )).firstMatch
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        // The labelled accessibility element spans the entire row on iOS 27;
        // tapping its center hits the label rather than the native switch.
        // Tap the trailing switch control itself to exercise the user's action.
        include.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        XCTAssertEqual(include.value as? String, "Included in appointment")
        // Capture settled screens and verify the selection survives app restart.
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.comfortMode", "NO"], testRunID: uiTestRunID)
        app.buttons["tab.Insights"].tap()
        XCTAssertTrue(app.buttons["insights.dateRange.week"].waitForExistence(timeout: 5))
        attachScreen("hybrid-insights-weekly")
        app.buttons["insights.dateRange.month"].tap()
        attachScreen("hybrid-insights-monthly")
        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        let review = app.buttons["appointment.reviewReport"]
        XCTAssertTrue(review.isEnabled)
        attachScreen("hybrid-visits")
        scrollUntilHittable(review, in: app.scrollViews.firstMatch)
        review.tap()
        let preview = app.staticTexts["appointment.reportPreviewText"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        XCTAssertTrue(preview.label.contains("Fictional tremor test event."))
        waitUntilHittableWithoutScrolling(preview)
        attachScreen("hybrid-report")
        openSettings()
        XCTAssertTrue(app.switches["Comfort Mode"].waitForExistence(timeout: 5))
        attachScreen("hybrid-settings")
    }

    func testMotionNavigationAndVoiceConsentBoundary() throws {
        app.buttons["tab.Home"].tap()
        XCTAssertTrue(app.buttons["tab.Home"].isSelected)
        app.buttons["tab.Insights"].tap()
        XCTAssertTrue(app.buttons["tab.Insights"].isSelected)
        XCTAssertTrue(app.buttons["insights.dateRange.week"].waitForExistence(timeout: 5))
        app.buttons["insights.dateRange.month"].tap()
        XCTAssertTrue(app.buttons["insights.dateRange.month"].isSelected)

        app.buttons["tab.Visits"].tap()
        let historyEntry = app.buttons["visits.openHistory"]
        XCTAssertTrue(historyEntry.waitForExistence(timeout: 5))
        historyEntry.tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5),
                      "The iOS 18+ zoom transition must preserve the native History destination and navigation.")
        XCTAssertTrue(app.buttons["tab.Visits"].exists,
                      "The bottom navigation remains available while History is pushed.")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["visits.openHistory"].waitForExistence(timeout: 5))

        app.buttons["tab.Home"].tap()
        let voiceShortcut = app.buttons["home.action.voice"]
        XCTAssertTrue(voiceShortcut.waitForExistence(timeout: 5))
        voiceShortcut.tap()
        XCTAssertTrue(app.buttons["Start recording"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Microphone input level"].exists,
                       "The input meter must remain absent until the user explicitly starts recording.")
        attachScreen("motion-voice-ready-no-recording")
        app.buttons["Start recording"].tap()
        XCTAssertTrue(app.buttons["Stop and review"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.descendants(matching: .any)["voice.inputLevel"].waitForExistence(timeout: 5))
        app.buttons["Stop and review"].tap()
        XCTAssertTrue(app.buttons["Play recording"].waitForExistence(timeout: 5))
        app.buttons["Discard recording and close"].tap()
    }

    func testBrandIntroductionAndWelcomePreviewPreserveDiary() throws {
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.welcomeCompleted.v1", "NO",
                                         "-parkinkind.holdBrandIntroForUITest"], showBrandIntro: true)
        XCTAssertTrue(app.buttons["brand.skipIntroduction"].waitForExistence(timeout: 3))
        attachScreen("brand-introduction")
        app.buttons["brand.skipIntroduction"].tap()
        XCTAssertTrue(app.buttons["welcome.getStarted"].waitForExistence(timeout: 5))
        attachScreen("welcome-after-introduction")
        app.buttons["welcome.getStarted"].tap()
        XCTAssertTrue(app.buttons["tab.Home"].waitForExistence(timeout: 5))
        let isolatedRunID = uiTestRunID
        app.buttons["tab.Track"].tap()
        app.buttons["home.quick.tremor"].tap()
        XCTAssertTrue(app.staticTexts["Fictional event saved on this iPhone."].waitForExistence(timeout: 5))
        app.buttons["tab.Home"].tap()
        app.navigationBars["Home"].buttons["home.openSettings"].tap()
        app.buttons["settings.previewWelcome"].tap()
        XCTAssertTrue(app.buttons["welcome.getStarted"].waitForExistence(timeout: 5))
        app.buttons["welcome.getStarted"].tap()
        XCTAssertTrue(app.buttons["tab.Home"].waitForExistence(timeout: 5))
        app.buttons["tab.Visits"].tap()
        app.buttons["visits.openHistory"].tap()
        XCTAssertTrue(app.staticTexts["Fictional tremor test event."].waitForExistence(timeout: 5),
                      "Previewing welcome must not clear the encrypted test diary.")
        app.terminate()
        app = launchApp(extraArguments: ["-parkinkind.holdBrandIntroForUITest"],
                        testRunID: isolatedRunID, showBrandIntro: true)
        XCTAssertTrue(app.buttons["brand.skipIntroduction"].waitForExistence(timeout: 3))
        app.buttons["brand.skipIntroduction"].tap()
        XCTAssertTrue(app.buttons["tab.Home"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["welcome.getStarted"].exists)
        app.buttons["tab.Visits"].tap()
        app.buttons["visits.openHistory"].tap()
        XCTAssertTrue(app.staticTexts["Fictional tremor test event."].waitForExistence(timeout: 5),
                      "Returning launch must reload the same isolated encrypted diary.")
    }

    func testHybridDarkComfortAndUrduLayouts() throws {
        let previousAppearance = XCUIDevice.shared.appearance
        defer {
            XCUIDevice.shared.appearance = previousAppearance == .unspecified ? .light : previousAppearance
        }
        XCUIDevice.shared.appearance = .dark
        app.terminate()
        app = launchApp(accessibilityTextSize: true)
        if app.buttons["welcome.getStarted"].waitForExistence(timeout: 2) {
            app.buttons["welcome.getStarted"].tap()
        }
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        attachScreen("hybrid-dark-home-large-text")
        let homeHelp = app.buttons["home.action.help"]
        scrollUntilFullyVisible(homeHelp, in: app.scrollViews.firstMatch, above: app.buttons["tab.Home"])
        XCTAssertTrue(homeHelp.isHittable)
        attachScreen("accessibility-home-help-fully-visible")
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
        attachScreen("hybrid-dark-track-large-text")
        openSettings()
        let comfort = app.switches["Comfort Mode"]
        XCTAssertTrue(comfort.waitForExistence(timeout: 5))
        if comfort.value as? String == "Off" { comfort.tap() }
        app.buttons["Done"].tap()
        let otherSymptom = app.buttons["home.quick.otherSymptom"]
        scrollUntilHittable(otherSymptom, in: app.scrollViews.firstMatch)
        XCTAssertTrue(otherSymptom.exists)
        attachScreen("hybrid-dark-comfort")

        XCUIDevice.shared.appearance = .light
        app.terminate()
        app = launchApp(languageCode: "ur", extraArguments: ["-pdbridge.comfortMode", "NO"])
        if app.buttons["welcome.getStarted"].waitForExistence(timeout: 2) {
            app.buttons["welcome.getStarted"].tap()
        }
        XCTAssertTrue(app.buttons["tab.Home"].waitForExistence(timeout: 5))
        attachScreen("hybrid-urdu-home-rtl")
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
        attachScreen("hybrid-urdu-rtl")
    }

    func testHomeShortcutsAndHistoryUnderVisits() throws {
        app.buttons["tab.Home"].tap()
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        for identifier in [
            "home.action.track", "home.action.medication", "home.action.voice",
            "home.action.sleepMood", "home.action.activity", "home.action.help"
        ] {
            XCTAssertTrue(app.buttons[identifier].exists, "Missing Home shortcut \(identifier)")
        }
        attachScreen("home-shortcuts")

        app.buttons["home.action.track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["tab.Track"].isSelected)

        app.buttons["tab.Home"].tap()
        app.buttons["home.action.sleepMood"].tap()
        let categoryPicker = app.descendants(matching: .any)["capture.category"]
        XCTAssertTrue(categoryPicker.waitForExistence(timeout: 5))
        XCTAssertTrue(categoryPicker.label.contains("Sleep"), "Sleep and mood shortcut should preselect the sleep category.")
        app.buttons["Cancel"].tap()

        app.buttons["home.action.medication"].tap()
        XCTAssertTrue(app.navigationBars["Medication schedules"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()

        app.buttons["home.action.voice"].tap()
        XCTAssertTrue(app.navigationBars["Voice note"].waitForExistence(timeout: 5))
        app.buttons["Cancel"].tap()

        let helpShortcut = app.buttons["home.action.help"]
        scrollUntilFullyVisible(helpShortcut, in: app.scrollViews.firstMatch, above: app.buttons["tab.Home"])
        helpShortcut.tap()
        attachScreen("home-help-after-shortcut")
        XCTAssertTrue(app.textFields["help.caregiverName"].waitForExistence(timeout: 5),
                      "The Home shortcut should present the existing caregiver Help form.")
        XCTAssertTrue(app.buttons["Done"].exists)
        app.buttons["Done"].tap()

        app.buttons["home.action.activity"].tap()
        XCTAssertTrue(app.buttons["tab.Visits"].isSelected)
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
        attachScreen("visits-history-entry")
    }

    func testResponsivenessAcrossFictionalDiarySizes() throws {
#if DEBUG
        let fixtures: [(label: String, count: Int)] = [
            ("empty", 0), ("typical", 100), ("larger", 2_000)
        ]
        var measurements: [String] = []

        for fixture in fixtures {
            app.terminate()
            let runID = UUID()

            // Seed once in an isolated, run-scoped encrypted test vault. The
            // timed startup below is a fresh process that only reloads it.
            if fixture.count > 0 {
                let seedApp = performanceTestApp(runID: runID, fixtureCount: fixture.count)
                seedApp.launch()
                XCTAssertTrue(seedApp.staticTexts["What would you like to do today?"].waitForExistence(timeout: 15))
                seedApp.buttons["tab.Visits"].tap()
                XCTAssertTrue(seedApp.staticTexts["Selected entries: 20"].waitForExistence(timeout: 8),
                              "The isolated \(fixture.count)-entry fixture should include 20 report entries before relaunch.")
                seedApp.terminate()
            }

            app = performanceTestApp(runID: runID, fixtureCount: nil)
            var startedAt = ProcessInfo.processInfo.systemUptime
            app.launch()
            XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 15))
            let startupMilliseconds = milliseconds(since: startedAt)
            if fixture.count > 0 {
                app.buttons["tab.Visits"].tap()
                XCTAssertTrue(app.staticTexts["Selected entries: 20"].waitForExistence(timeout: 8),
                              "The encrypted \(fixture.count)-entry diary should reload before further UI tasks.")
                app.buttons["tab.Home"].tap()
            }

            startedAt = ProcessInfo.processInfo.systemUptime
            app.buttons["tab.Track"].tap()
            XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
            let navigationMilliseconds = milliseconds(since: startedAt)

            startedAt = ProcessInfo.processInfo.systemUptime
            app.buttons["home.quick.tremor"].tap()
            let releaseSaveNotice = app.staticTexts["Manual event saved on this iPhone."]
            let debugSaveNotice = app.staticTexts["Fictional event saved on this iPhone."]
            let saveNoticeVisible = releaseSaveNotice.waitForExistence(timeout: 1)
                || debugSaveNotice.waitForExistence(timeout: 5)
            if !saveNoticeVisible {
                let hierarchy = XCTAttachment(string: app.debugDescription)
                hierarchy.name = "Quick event save accessibility hierarchy"
                hierarchy.lifetime = .keepAlways
                add(hierarchy)
                attachScreen("quick-event-save-confirmation-missing")
                app.buttons["tab.Visits"].tap()
                app.buttons["visits.openHistory"].tap()
                let savedEvent = app.staticTexts["Tremor recorded manually."]
                    .exists || app.staticTexts["Fictional tremor test event."].exists
                XCTAssertTrue(savedEvent, "Quick event was not persisted in the isolated encrypted diary.")
            }
            XCTAssertTrue(saveNoticeVisible,
                          "A successful manual event should show the build-appropriate save confirmation.")
            let saveMilliseconds = milliseconds(since: startedAt)

            startedAt = ProcessInfo.processInfo.systemUptime
            app.buttons["tab.Visits"].tap()
            if fixture.count > 0 {
                XCTAssertTrue(app.staticTexts["Selected entries: 20"].waitForExistence(timeout: 5),
                              "Saving another entry should preserve the selected fictional report entries.")
            }
            app.buttons["visits.openHistory"].tap()
            XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5))
            let historyMilliseconds = milliseconds(since: startedAt)

            startedAt = ProcessInfo.processInfo.systemUptime
            app.buttons["tab.Insights"].tap()
            XCTAssertTrue(app.buttons["tab.Insights"].isSelected,
                          "The Insights tab should become the active screen after leaving Visits History.")
            XCTAssertTrue(app.buttons["insights.dateRange.week"].waitForExistence(timeout: 5))
            if fixture.count > 0 {
                let savedEntries = app.staticTexts.matching(
                    NSPredicate(format: "label BEGINSWITH %@", "Saved entries: ")
                ).firstMatch
                XCTAssertTrue(savedEntries.waitForExistence(timeout: 5),
                              "Insights should show the fixture records after navigation away from History.")
                XCTAssertNotEqual(savedEntries.label, "Saved entries: 0",
                                  "The fictional diary should remain populated on Insights.")
            }
            let insightsMilliseconds = milliseconds(since: startedAt)

            startedAt = ProcessInfo.processInfo.systemUptime
            app.buttons["insights.dateRange.month"].tap()
            XCTAssertTrue(app.buttons["insights.dateRange.month"].isSelected,
                          "The populated or empty Insights chart must follow the selected period.")
            let chartUpdateMilliseconds = milliseconds(since: startedAt)

            app.buttons["tab.Visits"].tap()
            XCTAssertTrue(app.buttons["tab.Visits"].isSelected,
                          "The Visits tab should become active after returning from Insights.")
            XCTAssertTrue(app.navigationBars["Visits"].waitForExistence(timeout: 5),
                          "Returning from Insights should show the Visits root, not a hidden destination.")
            XCTAssertTrue(app.buttons["appointment.reviewReport"].waitForExistence(timeout: 5))
            let reportMilliseconds: Int
            if fixture.count == 0 {
                XCTAssertFalse(app.buttons["appointment.reviewReport"].isEnabled,
                               "An empty appointment report should remain unavailable until an entry is selected.")
                XCTAssertTrue(app.staticTexts["Nothing selected for this appointment yet"].exists)
                reportMilliseconds = 0
            } else {
                startedAt = ProcessInfo.processInfo.systemUptime
                let reportScroll = app.scrollViews["appointment.scrollView"]
                let reviewButton = app.buttons["appointment.reviewReport"]
                XCTAssertTrue(reviewButton.isEnabled,
                              "The selected fictional records should leave report preview available.")
                XCTAssertTrue(app.staticTexts["Selected entries: 20"].exists,
                              "The report should show 20 selected fictional entries before scrolling.")
                scrollUntilFullyVisible(reviewButton, in: reportScroll, above: app.buttons["tab.Visits"])
                reviewButton.tap()
                // Review report expands the printable preview itself; tapping
                // its disclosure header afterward would collapse it again.
                XCTAssertTrue(app.staticTexts["appointment.reportPreviewText"].waitForExistence(timeout: 8))
                reportMilliseconds = milliseconds(since: startedAt)
            }

            let line = "PERF_FIXTURE size=\(fixture.label) records=\(fixture.count) " +
                "startup_ms=\(startupMilliseconds) navigation_ms=\(navigationMilliseconds) " +
                "save_ms=\(saveMilliseconds) history_ms=\(historyMilliseconds) " +
                "insights_ms=\(insightsMilliseconds) chart_update_ms=\(chartUpdateMilliseconds) " +
                "report_ms=\(reportMilliseconds)"
            measurements.append(line)
            print(line)
            let measurementAttachment = XCTAttachment(string: line)
            measurementAttachment.name = "Responsiveness \(fixture.label) fictional diary"
            measurementAttachment.lifetime = .keepAlways
            add(measurementAttachment)
            app.terminate()
        }

        let attachment = XCTAttachment(string: measurements.joined(separator: "\n"))
        attachment.name = "Fictional diary responsiveness measurements"
        attachment.lifetime = .keepAlways
        add(attachment)
#else
        throw XCTSkip("The responsiveness fixtures are compiled only into Debug builds; run this check in Debug.")
#endif
    }

    func testComfortModeAtStandardTextSize() throws {
        app.terminate()
        app = launchApp()
        if app.buttons["welcome.getStarted"].waitForExistence(timeout: 2) { app.buttons["welcome.getStarted"].tap() }
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))
        openSettings()
        let comfort = app.switches["Comfort Mode"]
        XCTAssertTrue(comfort.waitForExistence(timeout: 5))
        if comfort.value as? String == "On" { comfort.tap() }
        XCTAssertEqual(comfort.value as? String, "Off", "This check uses standard system text sizing with Comfort Mode initially off.")
        comfort.tap()
        let onState = expectation(for: NSPredicate(format: "value == %@", "On"), evaluatedWith: comfort)
        wait(for: [onState], timeout: 5)
        XCTAssertEqual(comfort.value as? String, "On")
        app.buttons["Done"].tap()
        let tremor = app.buttons["home.quick.tremor"]
        let fall = app.buttons["home.quick.fall"]
        XCTAssertTrue(tremor.waitForExistence(timeout: 5))
        XCTAssertTrue(fall.waitForExistence(timeout: 5))
        XCTAssertGreaterThan(fall.frame.minY, tremor.frame.minY,
                             "Comfort Mode should reflow symptom cards into a single column at standard text size.")
        attachScreen("comfort-mode-standard-text")
    }

    func testWelcomeThenManualEventReachesAppointment() throws {
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.welcomeCompleted.v1", "NO"])
        let start = app.buttons["welcome.getStarted"]
        XCTAssertTrue(start.waitForExistence(timeout: 5))
        start.tap()
        app.buttons["tab.Track"].tap()
        let fall = app.buttons["Fall"]
        scrollUntilHittable(fall, in: app.scrollViews.firstMatch)
        fall.tap()
        openHistory()
        let include = app.switches.matching(
            NSPredicate(format: "identifier CONTAINS 'history.includeInAppointment'")
        ).firstMatch
        XCTAssertTrue(include.waitForExistence(timeout: 5))
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        XCTAssertEqual(include.value as? String, "Set aside from appointment")
        include.tap()
        XCTAssertTrue(include.waitForExistence(timeout: 5))
        XCTAssertEqual(include.value as? String, "Included in appointment")
        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Fictional fall test event."].exists)
    }

    func testFictionalDiaryToAppointmentAndUndo() throws {
        let original = "Fictional: walking paused at the kitchen doorway."
        let correction = "Fictional correction: hallway doorway. "
        let corrected = correction + original

        app.buttons["Write a note"].tap()
        let editor = noteEditor()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(original)
        // Dismiss the software keyboard and wait for save feedback before the
        // immediate History transition. This prevents XCTest from attempting
        // to tap through the sheet/keyboard animation.
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Note saved on this iPhone."].waitForExistence(timeout: 5))

        openHistory()
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        attachScreen("history")
        let search = app.textFields["Search history entries"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "History search should activate the keyboard before text entry.")
        search.typeText("kitchen doorway")
        XCTAssertTrue(app.staticTexts[original].exists)
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "kitchen doorway".count))
        search.typeText(XCUIKeyboardKey.return.rawValue)
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Submitting History search should dismiss the keyboard before editing.")

        let edit = app.buttons["Edit"].firstMatch
        scrollUntilFullyVisible(edit, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        edit.tap()
        let correctionEditor = noteEditor()
        XCTAssertTrue(correctionEditor.waitForExistence(timeout: 5))
        correctionEditor.tap()
        correctionEditor.press(forDuration: 1.0)
        let selectAll = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", "Select All")
        ).firstMatch
        XCTAssertTrue(selectAll.waitForExistence(timeout: 5))
        selectAll.tap()
        correctionEditor.typeText(corrected)
        XCTAssertEqual(correctionEditor.value as? String, corrected,
                       "The complete correction must be visible before saving.")
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(correctionEditor.waitForNonExistence(timeout: 5),
                      "Saving the correction should close the editor.")
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
        app.buttons["Original wording and corrections"].tap()
        XCTAssertTrue(app.staticTexts[original].exists)
        app.switches["Include in appointment"].tap()

        let visitsBackButton = app.navigationBars["History"].buttons.firstMatch
        XCTAssertTrue(visitsBackButton.waitForExistence(timeout: 5),
                      "History is pushed from Visits, so return with the Visits navigation back button.")
        visitsBackButton.tap()
        XCTAssertTrue(app.navigationBars["Visits"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
        attachScreen("appointment")
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        app.buttons["Set aside from this appointment"].tap()
        // The available-entry action and disabled report directly establish
        // that the item left this appointment; the count tile can be offscreen.
        XCTAssertTrue(app.buttons["Add to this appointment"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["appointment.reviewReport"].isEnabled)
        app.buttons["Add to this appointment"].tap()
        app.buttons["Print or save report"].tap()
        XCTAssertTrue(app.staticTexts["Report options opened. Choose a destination; nothing is saved yet."].waitForExistence(timeout: 5),
                      "The app must confirm that the print/export interface opened without claiming the report was saved.")
        // Terminate and relaunch the isolated UI-test app to dismiss UIKit's
        // system print sheet without choosing a printer or exporting a file.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))

        openHistory()
        app.buttons["Delete"].firstMatch.tap()
        XCTAssertFalse(app.staticTexts[corrected].exists)
        let undo = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Undo deletion' ")).firstMatch
        XCTAssertTrue(undo.waitForExistence(timeout: 5))
        undo.tap()
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
    }

    func testReleaseScreenshotSet() throws {
#if DEBUG
        throw XCTSkip("Release screenshot capture is verified in the Release configuration; Debug uses synthetic build copy.")
#else
        // Run only with the Release configuration. This per-run test vault
        // contains demonstration text, never the simulator's normal diary.
        let demonstration = "Example: paused briefly while walking through a doorway."
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.welcomeCompleted.v1", "NO", "-pdbridge.comfortMode", "NO"],
                        testRunID: uiTestRunID)
        let welcome = app.buttons["welcome.getStarted"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 5))
        attachScreen("release-welcome")
        welcome.tap()
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 5))
        attachScreen("release-home")
        app.buttons["tab.Track"].tap()
        let homeScroll = app.scrollViews["track.scrollView"]
        XCTAssertTrue(homeScroll.waitForExistence(timeout: 5))
        attachScreen("release-track")
        let logEvent = app.buttons["home.logEvent"]
        scrollUntilFullyVisible(logEvent, in: homeScroll, above: app.buttons["tab.Track"])
        logEvent.tap()
        XCTAssertTrue(app.navigationBars["Log an event"].waitForExistence(timeout: 5))
        attachScreen("release-event-picker")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))

        let voiceNote = app.buttons["track.voiceNote"]
        scrollUntilFullyVisible(voiceNote, in: homeScroll, above: app.buttons["tab.Track"])
        voiceNote.tap()
        XCTAssertTrue(app.buttons["Start recording"].waitForExistence(timeout: 5))
        attachScreen("release-voice-note")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))

        let help = app.buttons["home.help"]
        scrollUntilFullyVisible(help, in: homeScroll, above: app.buttons["tab.Track"])
        help.tap()
        XCTAssertTrue(app.textFields["help.caregiverName"].waitForExistence(timeout: 5))
        attachScreen("release-help")
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["home.quick.tremor"].waitForExistence(timeout: 5))

        app.buttons["Write a note"].tap()
        let editor = noteEditor()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(demonstration)
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        attachScreen("release-note-capture")
        app.scrollViews.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Note saved on this iPhone."].waitForExistence(timeout: 5),
                      "The demonstration note must be durably saved before the restart check.")

        // The app deliberately keeps success feedback visible and accessible.
        // Relaunch the same isolated test vault before taking marketing images,
        // so screenshots show the app's steady state instead of a transient toast.
        app.terminate()
        app = launchApp(testRunID: uiTestRunID)
        openHistory()
        XCTAssertTrue(app.staticTexts[demonstration].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Note saved on this iPhone."].exists)
        attachScreen("release-history")
        let include = app.switches.matching(NSPredicate(
            format: "identifier CONTAINS 'history.includeInAppointment'"
        )).firstMatch
        XCTAssertTrue(include.waitForExistence(timeout: 5), "The saved fictional note should expose its report-selection switch.")
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        XCTAssertEqual(include.value as? String, "Set aside from appointment")
        // SwiftUI exposes the labelled row and the native UISwitch as nested
        // accessibility elements on iOS 27. Tap the actual child switch.
        let nativeToggle = include.children(matching: .switch).firstMatch
        XCTAssertTrue(nativeToggle.waitForExistence(timeout: 5), "The labelled row should contain a native switch control.")
        XCTAssertEqual(nativeToggle.value as? String, "0")
        nativeToggle.tap()
        let includedState = expectation(for: NSPredicate(format: "value == %@", "1"), evaluatedWith: nativeToggle)
        wait(for: [includedState], timeout: 5)
        XCTAssertTrue(app.staticTexts["Added to appointment report."].waitForExistence(timeout: 5),
                      "The inclusion action should be confirmed before testing persistence.")

        app.terminate()
        app = launchApp(testRunID: uiTestRunID)
        app.buttons["tab.Insights"].tap()
        XCTAssertTrue(app.buttons["insights.dateRange.week"].waitForExistence(timeout: 5))
        attachScreen("release-insights")
        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[demonstration].exists)
        XCTAssertFalse(app.staticTexts["Added to appointment report."].exists)
        attachScreen("release-appointment-overview")
        let appointmentScroll = app.scrollViews["appointment.scrollView"]
        XCTAssertTrue(appointmentScroll.waitForExistence(timeout: 5))
        let reportText = appointmentScroll.staticTexts[demonstration]
        let appointmentTab = app.buttons["tab.Visits"]
        scrollUntilFullyVisible(reportText, in: appointmentScroll, above: appointmentTab)
        appointmentScroll.swipeUp(velocity: .slow)
        XCTAssertTrue(reportText.isHittable)
        attachScreen("release-appointment-detail")

        openSettings()
        let privacyLink = app.descendants(matching: .any)
            .matching(identifier: "settings.privacyPolicyLink").firstMatch
        XCTAssertTrue(privacyLink.waitForExistence(timeout: 5))
        let settingsScroll = app.scrollViews["settings.scrollView"]
        XCTAssertTrue(settingsScroll.waitForExistence(timeout: 5))
        for _ in 0..<8 where !privacyLink.isHittable ||
            privacyLink.frame.minY < settingsScroll.frame.minY ||
            privacyLink.frame.maxY > settingsScroll.frame.maxY {
            settingsScroll.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(privacyLink.isHittable)
        XCTAssertGreaterThanOrEqual(privacyLink.frame.minY, settingsScroll.frame.minY)
        XCTAssertLessThanOrEqual(privacyLink.frame.maxY, settingsScroll.frame.maxY)
        attachScreen("release-settings-privacy")

        // Capture the actual Release Home in Comfort Mode and system Dark Mode.
        // Reset only this test run's preference via launch arguments; no
        // simulator profile or user data is erased.
        settingsScroll.swipeDown(velocity: .slow)
        let comfort = app.switches["Comfort Mode"]
        for _ in 0..<5 where !comfort.isHittable { settingsScroll.swipeDown(velocity: .slow) }
        XCTAssertTrue(comfort.isHittable)
        if comfort.value as? String == "Off" { comfort.tap() }
        XCTAssertEqual(comfort.value as? String, "On")
        app.buttons["Done"].tap()
        app.buttons["tab.Home"].tap()
        attachScreen("release-comfort-home")

        let previousAppearance = XCUIDevice.shared.appearance
        defer {
            XCUIDevice.shared.appearance = previousAppearance == .unspecified ? .light : previousAppearance
        }
        XCUIDevice.shared.appearance = .dark
        app.terminate()
        app = launchApp(extraArguments: ["-pdbridge.comfortMode", "NO"], testRunID: uiTestRunID)
        app.buttons["tab.Home"].tap()
        attachScreen("release-dark-home")
#endif
    }

    func testPublishedPrivacyPolicyLink() throws {
        openSettings()
        let link = app.descendants(matching: .any)
            .matching(identifier: "settings.privacyPolicyLink").firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 5))
        scrollUntilHittable(link, in: app.scrollViews.firstMatch)
        XCTAssertTrue(link.isHittable)
        link.tap()
        let browser = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        XCTAssertTrue(browser.wait(for: .runningForeground, timeout: 10),
                      "Privacy Policy should open the published HTTPS page in Safari.")
        XCTAssertTrue(browser.webViews.staticTexts["Privacy Policy"].waitForExistence(timeout: 15),
                      "Safari should render the public policy heading.")
    }

    func testManualFallNearFallAndFreezingEventsReachAppointment() throws {
        let home = app.scrollViews.firstMatch
        let navigation = app.buttons["tab.Track"]
        for kind in ["Fall", "Near-fall", "Freezing"] {
            let shortcut = app.buttons[kind]
            scrollUntilFullyVisible(shortcut, in: home, above: navigation)
            shortcut.tap()
        }

        openHistory()
        for event in [
            "Fictional fall test event.",
            "Fictional near-fall test event.",
            "Fictional freezing test event."
        ] {
            XCTAssertTrue(app.staticTexts[event].waitForExistence(timeout: 5))
        }
        let inclusionSwitches = app.switches.matching(identifier: "Include in appointment")
        XCTAssertEqual(inclusionSwitches.count, 3)
        let notIncluded = app.switches.matching(NSPredicate(
            format: "label == %@ AND value == %@", "Include in appointment", "Set aside from appointment"
        ))
        for _ in 0..<3 {
            let next = notIncluded.firstMatch
            guard next.exists else { break }
            scrollUntilFullyVisible(next, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
            next.tap()
        }
        for index in 0..<inclusionSwitches.count {
            XCTAssertEqual(inclusionSwitches.element(boundBy: index).value as? String,
                           "Included in appointment")
        }

        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 3"].waitForExistence(timeout: 5))
        for event in [
            "Fictional fall test event.",
            "Fictional near-fall test event.",
            "Fictional freezing test event."
        ] {
            XCTAssertTrue(app.staticTexts[event].waitForExistence(timeout: 5))
        }
        attachScreen("manual-events-in-appointment")
    }

    func testStructuredSleepCaptureAndAppointmentCategoryFilter() throws {
        let logEvent = app.buttons["home.logEvent"]
        scrollUntilFullyVisible(logEvent, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        logEvent.tap()

        var category = app.descendants(matching: .any)
            .matching(identifier: "capture.category").firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: 5))
        category.tap()
        let sleepCategory = app.buttons["Sleep and energy"]
        XCTAssertTrue(sleepCategory.waitForExistence(timeout: 5))
        sleepCategory.tap()

        let sleepKind = app.buttons["capture.kind.sleep"]
        XCTAssertTrue(sleepKind.waitForExistence(timeout: 5))
        sleepKind.tap()
        let minutes = app.textFields["capture.sleepMinutes"]
        XCTAssertTrue(minutes.waitForExistence(timeout: 5))
        minutes.tap()
        minutes.typeText("420")
        XCTAssertEqual(minutes.value as? String, "420")
        let keyboardDone = app.buttons["capture.keyboardDone"]
        XCTAssertTrue(keyboardDone.waitForExistence(timeout: 5),
                      "The numeric keyboard needs an accessible dismissal action.")
        keyboardDone.tap()

        let quality = app.descendants(matching: .any)
            .matching(identifier: "capture.sleepQuality").firstMatch
        quality.tap()
        XCTAssertTrue(app.buttons["Mixed"].waitForExistence(timeout: 5))
        app.buttons["Mixed"].tap()
        let energy = app.descendants(matching: .any)
            .matching(identifier: "capture.energy").firstMatch
        energy.tap()
        XCTAssertTrue(app.buttons["Medium"].waitForExistence(timeout: 5))
        app.buttons["Medium"].tap()

        let author = app.descendants(matching: .any)
            .matching(identifier: "capture.author").firstMatch
        author.tap()
        let caregiverOption = app.buttons["Caregiver-assisted"]
        XCTAssertTrue(caregiverOption.waitForExistence(timeout: 5))
        caregiverOption.tap()
        attachScreen("structured-sleep-capture")

        let save = app.buttons["capture.save"]
        scrollUntilHittable(save, in: app.scrollViews["capture.scrollView"])
        save.tap()
        openHistory()

        XCTAssertTrue(app.staticTexts["Sleep recorded manually."].waitForExistence(timeout: 5))
        let authorLabel = app.staticTexts.matching(NSPredicate(
            format: "identifier BEGINSWITH %@ AND label == %@", "history.author.", "Caregiver-assisted"
        )).firstMatch
        XCTAssertTrue(authorLabel.waitForExistence(timeout: 5),
                      "History should preserve the caregiver-assisted author attribution.")
        attachScreen("structured-sleep-history")

        let include = app.switches.matching(NSPredicate(
            format: "identifier CONTAINS %@", "history.includeInAppointment"
        )).firstMatch
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        if include.value as? String == "Set aside from appointment" { include.tap() }

        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        let period = app.descendants(matching: .any)
            .matching(identifier: "appointment.period").firstMatch
        XCTAssertTrue(period.exists)
        period.tap()
        let sevenDays = app.buttons["Last 7 days"]
        XCTAssertTrue(sevenDays.waitForExistence(timeout: 5))
        sevenDays.tap()

        let categoryFilter = app.descendants(matching: .any)
            .matching(identifier: "appointment.categoryFilter").firstMatch
        categoryFilter.tap()
        let sleepFilter = app.buttons["Sleep and energy"]
        XCTAssertTrue(sleepFilter.waitForExistence(timeout: 5))
        sleepFilter.tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        attachScreen("appointment-sleep-filter")

        app.buttons["Preview printable report"].tap()
        let report = app.staticTexts.matching(NSPredicate(
            format: "label CONTAINS %@", "Self-reported sleep duration: 7 h 0 min"
        )).firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        XCTAssertTrue(report.label.contains("Recorded by: Caregiver-assisted"))
        XCTAssertTrue(report.label.contains("Self-reported sleep quality: Mixed"))
        XCTAssertFalse(report.label.contains("Mood recorded manually."),
                       "A non-selected category must not enter the appointment report.")

        app.buttons["tab.Track"].tap()
        scrollUntilFullyVisible(logEvent, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        logEvent.tap()
        category = app.descendants(matching: .any)
            .matching(identifier: "capture.category").firstMatch
        category.tap()
        let moodCategory = app.buttons["Mood and feelings"]
        XCTAssertTrue(moodCategory.waitForExistence(timeout: 5))
        moodCategory.tap()
        let moodKind = app.buttons["capture.kind.mood"]
        XCTAssertTrue(moodKind.waitForExistence(timeout: 5))
        moodKind.tap()
        let mood = app.descendants(matching: .any)
            .matching(identifier: "capture.mood").firstMatch
        mood.tap()
        XCTAssertTrue(app.buttons["Calm"].waitForExistence(timeout: 5))
        app.buttons["Calm"].tap()
        XCTAssertTrue(app.buttons["capture.save"].isEnabled)
        let saveMood = app.buttons["capture.save"]
        scrollUntilHittable(saveMood, in: app.scrollViews["capture.scrollView"])
        saveMood.tap()
        openHistory()
        XCTAssertTrue(app.staticTexts["Mood and feelings recorded manually."].waitForExistence(timeout: 5))
        app.buttons["tab.Insights"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(
            format: "label CONTAINS %@", "Mood and feelings: 1"
        )).firstMatch.waitForExistence(timeout: 5))
        attachScreen("insights-expanded-categories")
    }

    func testMedicationScheduleDoseLogSurvivesRelaunch() throws {
        let openSchedules = app.buttons["home.medicationSchedules"]
        scrollUntilFullyVisible(openSchedules, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        openSchedules.tap()
        XCTAssertTrue(app.navigationBars["Medication schedules"].waitForExistence(timeout: 5))
        attachScreen("medication-schedules-empty")

        let add = app.buttons["medication.addSchedule"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        let save = app.buttons["medication.saveSchedule"]
        let saveGuidance = app.staticTexts["medication.saveGuidance"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled)
        XCTAssertEqual(saveGuidance.label,
                       "Enter the medication name and prescribed dose to enable saving.")

        let name = app.textFields["medication.name"]
        let dose = app.textFields["medication.prescribedDose"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Fictional medication A")
        dose.tap()
        dose.typeText("Fictional dose text")
        XCTAssertEqual(name.value as? String, "Fictional medication A")
        XCTAssertEqual(dose.value as? String, "Fictional dose text")
        app.buttons["medication.keyboardDone"].tap()
        XCTAssertTrue(save.isEnabled)
        XCTAssertFalse(saveGuidance.exists)
        attachScreen("medication-schedule-entry")

        scrollUntilHittable(save, in: app.scrollViews["medication.scrollView"])
        save.tap()
        XCTAssertTrue(app.staticTexts["Fictional medication A"].waitForExistence(timeout: 5))
        let taken = app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "medication.taken."
        )).firstMatch
        let medicationScroll = app.scrollViews["medication.scrollView"]
        let sheetDone = app.buttons["Done"]
        for _ in 0..<8 {
            let hiddenByHeader = taken.frame.minY < sheetDone.frame.maxY + 1
            let belowScrollArea = taken.frame.maxY > medicationScroll.frame.maxY
            if taken.isHittable && !hiddenByHeader && !belowScrollArea { break }
            if hiddenByHeader {
                medicationScroll.swipeDown(velocity: .slow)
            } else {
                medicationScroll.swipeUp(velocity: .slow)
            }
        }
        XCTAssertTrue(taken.isEnabled)
        XCTAssertGreaterThanOrEqual(taken.frame.minY, sheetDone.frame.maxY,
                                     "The Taken action must be below the sheet navigation bar.")
        XCTAssertLessThanOrEqual(taken.frame.maxY, medicationScroll.frame.maxY,
                                 "The Taken action must be fully visible in the schedule scroll area.")
        taken.tap()
        attachScreen("medication-after-taken-action")
        XCTAssertTrue(app.buttons["Correct to Skip"].waitForExistence(timeout: 5),
                      "A saved Taken entry should offer a correction action and no longer offer an unrecorded Taken button.")
        XCTAssertFalse(app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "medication.taken."
        )).firstMatch.exists)
        attachScreen("medication-explicit-taken")

        app.terminate()
        app = launchApp(testRunID: uiTestRunID)
        let relaunchMedication = app.buttons["home.action.medication"]
        scrollUntilFullyVisible(relaunchMedication, in: app.scrollViews.firstMatch, above: app.buttons["tab.Home"])
        relaunchMedication.tap()
        XCTAssertTrue(app.staticTexts["Fictional medication A"].waitForExistence(timeout: 5))
        attachScreen("medication-after-relaunch")
        XCTAssertTrue(app.buttons["Correct to Skip"].waitForExistence(timeout: 5),
                      "The saved Taken state should remain visible after relaunch.")
        XCTAssertFalse(app.buttons.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "medication.taken."
        )).firstMatch.exists)
        app.buttons["Done"].tap()
        openHistory()
        let historyDose = app.descendants(matching: .any).matching(NSPredicate(
            format: "label CONTAINS %@", "Fictional medication A"
        )).firstMatch
        XCTAssertTrue(historyDose.waitForExistence(timeout: 5))
    }

    func testInsightsAndAppointmentPreviewUseSavedSelection() throws {
        let note = "Fictional report preview entry."
        app.buttons["home.writeNote"].tap()
        let editor = noteEditor()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(note)
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["Save"].firstMatch.tap()

        openHistory()
        let include = app.switches.matching(
            NSPredicate(format: "identifier CONTAINS 'history.includeInAppointment'")
        ).firstMatch
        XCTAssertTrue(include.waitForExistence(timeout: 5))
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        XCTAssertEqual(include.value as? String, "Set aside from appointment")
        include.tap()
        XCTAssertEqual(include.value as? String, "Included in appointment")
        XCTAssertTrue(app.descendants(matching: .any)
            .matching(identifier: "history.dateWindow").firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)
            .matching(identifier: "history.kindFilter").firstMatch.exists)
        XCTAssertTrue(app.descendants(matching: .any)
            .matching(identifier: "history.sourceFilter").firstMatch.exists)

        app.buttons["tab.Insights"].tap()
        XCTAssertTrue(app.navigationBars["Insights"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Saved entries: 1"].waitForExistence(timeout: 5))
        attachScreen("insights-with-fictional-entry")

        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts["Selected entries: 1"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts[note].exists)
        let preview = app.buttons["Preview printable report"]
        XCTAssertTrue(preview.waitForExistence(timeout: 5))
        preview.tap()
        let report = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS %@", "Recorded wording: \(note)")
        ).firstMatch
        XCTAssertTrue(report.waitForExistence(timeout: 5))
        XCTAssertTrue(report.label.contains(note))
        attachScreen("appointment-shared-report-preview")
    }

    func testScrollableScreensAndVisibleControls() throws {
        attachScreen("home-before-scroll")
        let homeScroll = app.scrollViews.firstMatch
        let talk = app.buttons["home.talkDemo"]
        let help = app.buttons["home.help"]
        scrollUntilFullyVisible(help, in: homeScroll, above: app.buttons["tab.Track"])
        XCTAssertTrue(help.isHittable)
        // Help is above Talk in the Home scroll flow. Scroll toward each
        // control in document order so the second assertion does not move the
        // already-checked Help control farther offscreen.
        scrollUntilFullyVisible(talk, in: homeScroll, above: app.buttons["tab.Track"])
        XCTAssertTrue(talk.isHittable)
        attachScreen("home-bottom-controls")
        talk.tap()
        XCTAssertTrue(app.staticTexts["Scripted Talk demonstration"].waitForExistence(timeout: 5))
        attachScreen("talk-demo")
        XCTAssertTrue(app.buttons["Stop without saving"].isHittable)
        app.buttons["Stop without saving"].tap()
        XCTAssertFalse(app.buttons["Stop without saving"].waitForExistence(timeout: 2),
                       "Stopping the scripted demo must close its sheet before Home actions are available.")
        let writeNote = app.buttons["home.writeNote"]
        XCTAssertTrue(writeNote.waitForExistence(timeout: 5))
        XCTAssertTrue(writeNote.isHittable)

        // Add only fictional text to this run's isolated encrypted vault.
        writeNote.tap()
        let editor = noteEditor()
        editor.tap()
        editor.typeText("Fictional scroll check note.")
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 3))
        app.buttons["Hide keyboard"].tap()
        XCTAssertFalse(app.keyboards.firstMatch.exists)
        app.scrollViews.buttons["Save"].firstMatch.tap()

        openHistory()
        let include = app.switches.matching(NSPredicate(format: "identifier CONTAINS 'history.includeInAppointment'" )).firstMatch
        XCTAssertTrue(include.waitForExistence(timeout: 5))
        scrollUntilFullyVisible(include, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        XCTAssertTrue(include.isHittable)
        XCTAssertEqual(include.value as? String, "Set aside from appointment")
        attachScreen("history-card-and-toggle")
        let delete = app.buttons["Delete"].firstMatch
        scrollUntilFullyVisible(delete, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        attachScreen("history-bottom-controls")

        app.navigationBars["History"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Visits"].waitForExistence(timeout: 5))
        let reviewReport = app.buttons["appointment.reviewReport"]
        scrollUntilFullyVisible(reviewReport, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        attachScreen("appointment-bottom-controls")

        openSettings()
        XCTAssertTrue(app.staticTexts["Encrypted backup"].waitForExistence(timeout: 5))
        let privacyNotice = app.staticTexts["settings.privacyNotice"]
        XCTAssertTrue(privacyNotice.exists)
        XCTAssertTrue(privacyNotice.label.contains("type a name and number in Help"))
        XCTAssertFalse(privacyNotice.label.contains("system contact picker"))
        let comfort = app.switches["Comfort Mode"]
        XCTAssertTrue(comfort.exists)
        XCTAssertTrue(comfort.isHittable)
        XCTAssertTrue(["On", "Off"].contains(comfort.value as? String ?? ""))
        let reminder = app.switches["Daily journal reminder"]
        XCTAssertTrue(reminder.exists)
        XCTAssertTrue(reminder.isHittable)
        XCTAssertTrue(["On", "Off"].contains(reminder.value as? String ?? ""))
        attachScreen("settings-toggle-controls")
        let deleteAll = app.buttons["Delete all observations"]
        scrollUntilFullyVisible(deleteAll, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        attachScreen("settings-bottom-controls")
        app.buttons["Done"].tap()
    }

    func testAccessibilityTextSizeAndHomeNavigation() throws {
        let previousAppearance = XCUIDevice.shared.appearance
        // The system may report .unspecified for a user-selected Light Mode;
        // XCUITest cannot restore that sentinel, so restore the observed
        // pre-test appearance (Light) in that case.
        defer {
            XCUIDevice.shared.appearance = previousAppearance == .unspecified ? .light : previousAppearance
        }
        XCUIDevice.shared.appearance = .dark
        app.terminate()
        app = launchApp(accessibilityTextSize: true)
        if app.buttons["welcome.getStarted"].waitForExistence(timeout: 2) { app.buttons["welcome.getStarted"].tap() }
        XCTAssertTrue(app.staticTexts["What would you like to do today?"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.navigationBars["Home"].exists)
        attachScreen("dark-appearance-large-text-home")
        app.buttons["tab.Track"].tap()
        XCTAssertTrue(app.navigationBars["Track"].exists)
        let talk = app.buttons["home.talkDemo"]
        let help = app.buttons["home.help"]
        let nav = app.buttons["tab.Track"]
        scrollUntilFullyVisible(help, in: app.scrollViews.firstMatch, above: nav)
        scrollUntilFullyVisible(talk, in: app.scrollViews.firstMatch, above: nav)
        attachScreen("dark-home-bottom-controls")
        let history = app.buttons["home.openHistory"]
        scrollUntilFullyVisible(history, in: app.scrollViews.firstMatch, above: app.buttons["tab.Track"])
        XCTAssertTrue(history.isHittable)
    }

    func testCaregiverHelpManualEntryOpensAndExits() throws {
        let home = app.scrollViews.firstMatch
        let help = app.buttons["home.help"]
        scrollUntilFullyVisible(help, in: home, above: app.buttons["tab.Track"])
        XCTAssertTrue(help.isHittable)
        help.tap()
        XCTAssertTrue(app.textFields["help.caregiverName"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.textFields["help.caregiverPhone"].exists)
        let review = app.buttons["help.reviewCallDetails"]
        XCTAssertTrue(review.exists)
        XCTAssertFalse(review.isEnabled)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["home.help"].waitForExistence(timeout: 5))
    }

    func testCaregiverPhoneValidationRejectsTooFewDigits() throws {
        let home = app.scrollViews.firstMatch
        let help = app.buttons["home.help"]
        scrollUntilFullyVisible(help, in: home, above: app.buttons["tab.Track"])
        help.tap()
        let nameField = app.textFields["help.caregiverName"]
        let phoneField = app.textFields["help.caregiverPhone"]
        let review = app.buttons["help.reviewCallDetails"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10))
        nameField.tap()
        nameField.typeText("Fictional QA Caregiver")
        phoneField.tap()
        phoneField.typeText("12")
        XCTAssertEqual(phoneField.value as? String, "12")
        let keyboardDone = app.buttons["help.keyboardDone"]
        XCTAssertTrue(keyboardDone.waitForExistence(timeout: 3))
        keyboardDone.tap()
        XCTAssertTrue(app.staticTexts["help.phoneValidationError"].waitForExistence(timeout: 5))
        XCTAssertFalse(review.isEnabled)
    }

    func testManualCaregiverReviewCanBeCancelledWithoutOpeningPhone() throws {
        let home = app.scrollViews.firstMatch
        let help = app.buttons["home.help"]
        scrollUntilFullyVisible(help, in: home, above: app.buttons["tab.Track"])
        help.tap()
        let nameField = app.textFields["help.caregiverName"]
        let phoneField = app.textFields["help.caregiverPhone"]
        let review = app.buttons["help.reviewCallDetails"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10))
        XCTAssertFalse(review.isEnabled)
        nameField.tap()
        nameField.typeText("Fictional QA Caregiver")
        phoneField.tap()
        phoneField.typeText("2025550108")
        let keyboardDone = app.buttons["help.keyboardDone"]
        XCTAssertTrue(keyboardDone.waitForExistence(timeout: 3))
        keyboardDone.tap()
        scrollUntilHittable(review, in: app.scrollViews.firstMatch)
        XCTAssertTrue(review.isEnabled)
        review.tap()

        XCTAssertTrue(app.staticTexts["Review call"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["help.reviewCaregiverName"].label, "Caregiver: Fictional QA Caregiver")
        XCTAssertEqual(app.staticTexts["help.reviewPhoneNumber"].label, "Phone number: 2025550108")
        XCTAssertTrue(app.buttons["help.openPhone"].exists)
        let cancel = app.buttons["help.cancelReview"]
        XCTAssertTrue(cancel.exists)
        cancel.tap()

        XCTAssertTrue(review.waitForExistence(timeout: 5))
        XCTAssertFalse(review.isEnabled, "Cancel should clear the transient name and number.")
        XCTAssertFalse(app.buttons["help.openPhone"].exists)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["home.help"].waitForExistence(timeout: 5))
    }

    func testTalkDemoReviewSaveReturnsHomeAndStoresFictionalText() throws {
        app.buttons["home.talkDemo"].tap()
        XCTAssertTrue(app.staticTexts["Scripted Talk demonstration"].waitForExistence(timeout: 5))
        app.buttons["A fictional pause happened during a walk."].tap()
        app.buttons["Continue"].tap()
        app.buttons["Morning"].tap()
        app.buttons["Continue"].tap()
        app.buttons["The fictional person noticed it."].tap()
        app.buttons["Review fictional note"].tap()

        XCTAssertTrue(app.staticTexts["Review the sample before saving"].waitForExistence(timeout: 5))
        let save = app.buttons["Save fictional note to History"]
        XCTAssertTrue(save.isHittable)
        save.tap()

        let writeNote = app.buttons["home.writeNote"]
        XCTAssertTrue(writeNote.waitForExistence(timeout: 5))
        XCTAssertTrue(writeNote.isHittable)
        openHistory()
        let sample = app.staticTexts.matching(NSPredicate(
            format: "label CONTAINS %@", "Fictional scripted demonstration. A fictional pause happened during a walk."
        )).firstMatch
        XCTAssertTrue(sample.waitForExistence(timeout: 5))
    }

    func testGujaratiTextPreservesKeyboardEditAndAppointment() throws {
        try exerciseUnicodeNote("કાલ્પનિક નોંધ: ચાલ ધીમી હતી.", screenshotName: "gujarati")
    }

    func testHindiTextPreservesKeyboardEditAndAppointment() throws {
        try exerciseUnicodeNote("काल्पनिक नोट: चाल धीमी थी।", screenshotName: "hindi")
    }

    func testUrduTextPreservesKeyboardEditAndAppointment() throws {
        try exerciseUnicodeNote("فرضی نوٹ: چال دھیمی تھی۔", screenshotName: "urdu-mixed")
    }

    func testUrduNoteUsesRTLAndIsSearchable() throws {
        app.terminate()
        app = launchApp(languageCode: "ur")
        XCTAssertTrue(app.buttons["home.writeNote"].waitForExistence(timeout: 15))
        app.buttons["home.writeNote"].tap()
        let original = "فرضی نوٹ — چال دھیمی تھی۔"
        let editor = noteEditor()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(original)
        XCTAssertEqual(editor.value as? String, original)
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["محفوظ کریں"].firstMatch.tap()

        openHistory()
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        attachScreen("urdu-history")
        let search = app.textFields["Search history entries"]
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "History search should activate the keyboard before text entry.")
        search.typeText("دھیمی")
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "دھیمی".utf16.count))
        let include = app.switches.matching(NSPredicate(format: "identifier CONTAINS 'history.includeInAppointment'")).firstMatch
        if include.value as? String == "Set aside from appointment" { include.tap() }
        app.buttons["tab.Visits"].tap()
        XCTAssertFalse(app.keyboards.firstMatch.exists,
                       "Switching away from History must dismiss the search keyboard.")
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        attachScreen("urdu-appointment")
    }

    private func exerciseUnicodeNote(_ original: String, screenshotName: String) throws {
        app.buttons["home.writeNote"].tap()
        let editor = noteEditor()
        XCTAssertTrue(editor.waitForExistence(timeout: 5))
        editor.tap()
        editor.typeText(original)
        XCTAssertEqual(editor.value as? String, original,
                       "The exact fictional Unicode string must be visible before saving.")

        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["Save"].firstMatch.tap()

        openHistory()
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        attachScreen("\(screenshotName)-history-original")
        let search = app.textFields["Search history entries"]
        search.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5),
                      "History search should activate the keyboard before text entry.")
        search.typeText(original)
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: original.utf16.count))
        search.typeText(XCUIKeyboardKey.return.rawValue)
        XCTAssertFalse(app.keyboards.firstMatch.exists, "Submitting History search should dismiss the keyboard before editing.")

        let edit = app.buttons["Edit"].firstMatch
        scrollUntilFullyVisible(edit, in: app.scrollViews.firstMatch, above: app.buttons["tab.Visits"])
        edit.tap()
        let correctionEditor = noteEditor()
        correctionEditor.tap()
        correctionEditor.press(forDuration: 1.0)
        let correctionSelectAll = app.descendants(matching: .any).matching(
            NSPredicate(format: "label == %@", "Select All")
        ).firstMatch
        XCTAssertTrue(correctionSelectAll.waitForExistence(timeout: 5))
        correctionSelectAll.tap()
        let corrected = original + " corrected"
        correctionEditor.typeText(corrected)
        XCTAssertEqual(correctionEditor.value as? String, corrected,
                       "The complete corrected wording must be visible before saving.")
        if app.buttons["Hide keyboard"].exists { app.buttons["Hide keyboard"].tap() }
        app.scrollViews.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
        app.buttons["Original wording and corrections"].tap()
        XCTAssertTrue(app.staticTexts[original].waitForExistence(timeout: 5))

        let include = app.switches.matching(NSPredicate(format: "identifier CONTAINS 'history.includeInAppointment'")).firstMatch
        XCTAssertTrue(include.waitForExistence(timeout: 5))
        if include.value as? String == "Set aside from appointment" { include.tap() }

        app.terminate()
        app.launch()
        openHistory()
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
        app.buttons["tab.Visits"].tap()
        XCTAssertTrue(app.staticTexts[corrected].waitForExistence(timeout: 5))
        attachScreen("\(screenshotName)-appointment")
    }

    private func launchApp(
        accessibilityTextSize: Bool = false,
        languageCode: String = "en",
        extraArguments: [String] = [],
        testRunID: UUID? = nil,
        showBrandIntro: Bool = false
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--pdbridge-uitest", "-pdbridge.language", languageCode]
            + (showBrandIntro ? [] : ["-parkinkind.skipBrandIntro"]) + extraArguments
        app.launchArguments += ["-UIPreferredContentSizeCategoryName",
            accessibilityTextSize ? "UICTContentSizeCategoryAccessibilityXXXL" : "UICTContentSizeCategoryLarge"]
        uiTestRunID = testRunID ?? UUID()
        app.launchEnvironment["PDBRIDGE_UI_TEST_RUN_ID"] = uiTestRunID.uuidString
        app.launch()
        return app
    }

    private func performanceTestApp(runID: UUID, fixtureCount: Int?) -> XCUIApplication {
        let configuredApp = XCUIApplication()
        configuredApp.launchArguments = [
            "--pdbridge-uitest", "-parkinkind.skipBrandIntro", "-pdbridge.language", "en",
            "-pdbridge.welcomeCompleted.v1", "YES",
            "-pdbridge.comfortMode", "NO",
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryLarge"
        ]
        configuredApp.launchEnvironment["PDBRIDGE_UI_TEST_RUN_ID"] = runID.uuidString
        if let fixtureCount {
            configuredApp.launchEnvironment["PDBRIDGE_UI_TEST_PERFORMANCE_FIXTURE_COUNT"] = String(fixtureCount)
        }
        return configuredApp
    }

    private func milliseconds(since start: TimeInterval) -> Int {
        Int((ProcessInfo.processInfo.systemUptime - start) * 1_000)
    }

    private func openHistory() {
        if app.navigationBars["History"].exists || app.navigationBars["تاریخ"].exists { return }
        app.buttons["tab.Visits"].tap()
        let openHistory = app.buttons["visits.openHistory"]
        XCTAssertTrue(openHistory.waitForExistence(timeout: 5), "Visits should expose History directly.")
        openHistory.tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 5)
            || app.navigationBars["تاریخ"].waitForExistence(timeout: 5))
    }

    private func openSettings() {
        app.buttons["tab.Track"].tap()
        app.buttons["home.openSettings"].tap()
        XCTAssertTrue(app.scrollViews["settings.scrollView"].waitForExistence(timeout: 5))
    }

    private func noteEditor() -> XCUIElement {
        app.textViews.matching(NSPredicate(
            format: "label == %@ OR label == %@", "Note text", "Fictional note text"
        )).firstMatch
    }

    private func scrollUntilHittable(_ element: XCUIElement, in scroll: XCUIElement) {
        for _ in 0..<8 where !element.isHittable { scroll.swipeUp(velocity: .slow) }
        XCTAssertTrue(element.isHittable, "Expected control to be reachable by vertical scrolling: \(element)")
    }

    private func waitUntilHittableWithoutScrolling(_ element: XCUIElement,
                                                   timeout: TimeInterval = 5) {
        let visible = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND hittable == true"),
            object: element
        )
        XCTAssertEqual(XCTWaiter.wait(for: [visible], timeout: timeout), .completed,
                       "Expected the report preview to become visible without manual scrolling.")
    }

    private func scrollUntilFullyVisible(_ element: XCUIElement, in scroll: XCUIElement, above navigation: XCUIElement) {
        for _ in 0..<8 where !element.isHittable || element.frame.maxY > navigation.frame.minY + 1 {
            scroll.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.isHittable, "Expected control to be hittable after scrolling: \(element)")
        XCTAssertLessThanOrEqual(element.frame.maxY, navigation.frame.minY + 1,
                                  "Bottom navigation overlaps the final interactive control.")
    }

    private func attachScreen(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

}
