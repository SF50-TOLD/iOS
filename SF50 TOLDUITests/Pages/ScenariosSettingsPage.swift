import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class ScenariosSettingsPage: BasePage {

  /// Default scenario names from `Scenario.defaultScenarios()`.
  private static let defaultScenarioNames = [
    "OAT +10\u{00B0}C",
    "OAT -10\u{00B0}C",
    "Wind Speed +10 kn",
    "Wind Speed -10 kn",
    "Weight +200 lbs",
    "Weight -200 lbs",
    "Flaps 50"
  ]

  func addScenario() async throws -> ScenarioDetailPage {
    var addButton = app.buttons["Add Scenario"].firstMatch
    var scrollAttempts = 0
    while !addButton.exists && scrollAttempts < 3 {
      app.swipeUp()
      scrollAttempts += 1
      addButton = app.buttons["Add Scenario"].firstMatch
    }
    try #require(await addButton.wait(timeout: 2), "Add Scenario button should exist")
    await tapAndEnsureNavigation(
      element: addButton,
      expectedElement: app.textFields["scenarioNameField"]
    )
    return ScenarioDetailPage(app: app)
  }

  func scenarioExists(_ name: String) async -> Bool {
    let text = app.staticTexts[name]

    // Wait briefly for data to render after restore
    if await text.wait(timeout: 3) { return true }

    // Scroll to top before searching downward
    app.scrollToTop()
    if await text.wait(timeout: 1) { return true }

    var findAttempts = 0
    while !text.exists && findAttempts < 10 {
      app.swipeUp()
      findAttempts += 1
    }
    return text.exists
  }

  /// Whether the scenario's row has left the list, allowing for one still on its way out.
  ///
  /// For a row that was on screen, as one just deleted is: a row that stays keeps its place in the
  /// hierarchy, so there is no list to search.
  func scenarioIsGone(_ name: String) async -> Bool {
    await app.staticTexts[name].waitUntilGone(timeout: 3)
  }

  func deleteScenario(_ name: String) async {
    let deleteButton = app.buttons["Delete"]

    for _ in 0..<5 {
      let text = app.staticTexts[name].firstMatch
      guard await scrollToElement(text) != nil else { return }

      // Swipe on the containing cell/button row rather than the text itself
      // to reliably trigger SwiftUI's .onDelete modifier
      let cell = app.cells.containing(.staticText, identifier: name).firstMatch
      let target = cell.exists ? cell : text
      target.swipeLeft(velocity: .fast)
      if await deleteButton.wait(timeout: 1) { break }
    }

    if await deleteButton.wait(timeout: 2) {
      // The Delete button (and any confirmation) disappears once the tap
      // registers; a single forceTap is intermittently dropped on iPad, so
      // retry until it's gone.
      await deleteButton.tap(until: {
        await deleteButton.waitUntilGone(timeout: 2)
      })
    }
  }

  func openScenario(_ name: String) async throws -> ScenarioDetailPage {
    // Mirror the search strategy from `scenarioExists`: wait briefly for the
    // row to appear in case the SwiftData write + List refresh after goBack
    // is still settling, then scroll to find it if it landed below the fold.
    try #require(await scenarioExists(name), "Scenario \(name) should exist")
    let text = app.staticTexts[name]
    await tapAndEnsureNavigation(
      element: text,
      expectedElement: app.textFields["scenarioNameField"]
    )
    return ScenarioDetailPage(app: app)
  }

  func deleteAllScenarios() async {
    // Delete each default scenario by name. Each name may appear in both the
    // takeoff and landing sections, so loop until it no longer exists.
    for name in Self.defaultScenarioNames {
      app.scrollToTop()
      var iterations = 0
      while app.staticTexts[name].exists && iterations < 5 {
        await deleteScenario(name)
        app.scrollToTop()
        iterations += 1
      }
    }
  }

  func tapRestoreDefaults() throws {
    var button = app.buttons["Restore Default Scenarios"].firstMatch
    var scrollAttempts = 0
    while !button.exists && scrollAttempts < 5 {
      app.swipeUp()
      scrollAttempts += 1
      button = app.buttons["Restore Default Scenarios"].firstMatch
    }
    try #require(button.exists, "Restore Default Scenarios button should exist")
    forceTap(button)
  }

  func goBack() async {
    await tapBackButton()
  }
}
