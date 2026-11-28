//
//  lottoApp2UITests.swift
//  lottoApp2UITests
//
//  Created by Jarosław Wojtasik on 03/07/2025.
//

import XCTest

// `nonisolated`: XCTestCase's overridden members are nonisolated, so the target's default MainActor
// isolation can't apply to the subclass. Individual test methods opt in with @MainActor as usual.
nonisolated final class lottoApp2UITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// SC-001 / SC-007: the MBNet card is on screen at launch and shows every field it is supposed to.
    @MainActor
    func testMBNetCardIsListedAtLaunchWithAllFields() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(
            app.staticTexts["MBNet Server"].waitForExistence(timeout: 5),
            "MBNet must be listed whether or not it has ever synced"
        )

        // Compact width (spec 007) keeps the fields behind the disclosure button; the full card at regular
        // width has no such button and shows them straight away.
        let showDetails = app.buttons["Show details"]
        let isCompact = showDetails.exists
        if isCompact {
            showDetails.tap()
            XCTAssertTrue(app.buttons["Hide details"].waitForExistence(timeout: 5),
                          "the compact card did not expand")
        }
        for label in [isCompact ? "Records" : "records", "First Record:", "Latest Record:"] {
            XCTAssertTrue(app.staticTexts[label].exists, "card is missing the '\(label)' field")
        }

        // FR-018: every card has a sync button — "Fetch" until the first sync, "Refresh" after it (spec 008).
        // The simulator may or may not hold synced data, so the card's own status says which to expect.
        let syncLabel = app.staticTexts["Not synced"].firstMatch.exists ? "Fetch" : "Refresh"
        // The compact button is icon-only and named for accessibility; the full card's has a text label.
        let syncButton = isCompact
            ? app.buttons[syncLabel]
            : app.buttons.containing(.staticText, identifier: syncLabel).firstMatch
        XCTAssertTrue(syncButton.exists, "card is missing its '\(syncLabel)' button")
    }

    // `testLaunchPerformance` (Xcode boilerplate) was removed: it relaunched the app five times for ~6
    // minutes, asserted nothing, and destabilised the combined unit+UI run. Launch timing belongs in a
    // dedicated performance run, not in the default test action.
}
