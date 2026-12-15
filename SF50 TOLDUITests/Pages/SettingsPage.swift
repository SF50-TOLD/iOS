import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class SettingsPage: BasePage {

  // MARK: - Elements

  var aircraftTypePicker: XCUIElement {
    app.descendants(matching: .any)["aircraftTypePicker"].firstMatch
  }
  var thrustScheduleToggle: XCUIElement { app.switches["updatedThrustScheduleToggle"] }
  var weightField: XCUIElement { app.textFields["weightField"] }
  var safetyFactorDryField: XCUIElement { app.textFields["safetyFactorDryField"] }
  var safetyFactorContaminatedField: XCUIElement {
    app.textFields["safetyFactorContaminatedField"]
  }
  var selectModelToggle: XCUIElement { app.buttons["selectModelToggle"] }
  var timeZoneDisplayPicker: XCUIElement {
    app.descendants(matching: .any)["timeZoneDisplayPicker"].firstMatch
  }
  var useDefaultFactorsButton: XCUIElement { app.buttons["useDefaultFactorsButton"] }
  var isThrustScheduleToggleVisible: Bool {
    get async {
      await thrustScheduleToggle.wait(timeout: 1)
    }
  }
  /// Whether the thrust schedule toggle is gone, allowing for one still on its way out.
  var isThrustScheduleToggleHidden: Bool {
    get async {
      await thrustScheduleToggle.waitUntilGone(timeout: 1)
    }
  }

  // MARK: - Actions

  func selectAircraftModel(_ model: String) async throws {
    try #require(await aircraftTypePicker.wait(timeout: 2), "Aircraft picker should exist")
    await ensureHittable(aircraftTypePicker)
    let option = app.buttons[model]
    // Opening the picker is a single tap that iPad/Liquid Glass can drop;
    // escalate the tap until the option appears before selecting it.
    let opened = await aircraftTypePicker.tap(
      untilExists: option,
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(opened, "Aircraft option \"\(model)\" should appear after opening the picker")
    forceTap(option)
  }

  func setEmptyWeight(_ weight: String) async throws {
    try #require(await weightField.wait(timeout: 2), "Weight field should exist")
    await weightField.enter(weight, app: app)
  }

  func setSafetyFactorDry(_ value: String) async throws {
    try #require(
      await safetyFactorDryField.wait(timeout: 2),
      "Safety factor dry field should exist"
    )
    await safetyFactorDryField.enter(value, app: app)
  }

  func selectPerformanceModel(_ model: String) async throws {
    let toggle = try #require(await scrollToElement(selectModelToggle), "Model toggle should exist")
    // On iOS 26 a MenuPickerStyle option renders as a menuItem or a button, and a
    // single Liquid Glass tap on the picker can be dropped. Open the menu,
    // re-tapping until an option appears in either form, then select it.
    let menuItem = app.menuItems[model].firstMatch
    let button = app.buttons[model].firstMatch
    let popUpButton = app.popUpButtons[model].firstMatch
    for _ in 0..<4 {
      if menuItem.exists || button.exists || popUpButton.exists { break }
      forceTap(toggle)
      _ = await menuItem.wait(timeout: 1)
    }
    let option = [menuItem, button, popUpButton].first(where: \.exists)
    forceTap(
      try #require(
        option,
        "Performance model option \"\(model)\" should appear after opening the picker"
      )
    )
  }

  func selectTimeZone(_ zone: String) async throws {
    await revealTimeZonePicker()
    try #require(await timeZoneDisplayPicker.wait(timeout: 2), "Time zone picker should exist")
    await ensureHittable(timeZoneDisplayPicker)
    let option = app.buttons[zone]
    // Opening the picker is a single tap that iPad/Liquid Glass can drop;
    // escalate the tap until the option appears before selecting it.
    let opened = await timeZoneDisplayPicker.tap(
      untilExists: option,
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(opened, "Time zone option \"\(zone)\" should appear after opening the picker")
    forceTap(option)
  }

  /// Reveal the Time Zone picker, whose row is lazily rendered near the bottom of
  /// the Settings form. `scrollToElement(_:)`'s collection-view scroll does not
  /// reach the iOS 26 Settings container, and a single whole-screen scroll can
  /// race the lazy render under load — so swipe the whole screen up, pausing for
  /// the row to materialize, until the picker is hittable.
  private func revealTimeZonePicker() async {
    for _ in 0..<12 {
      if timeZoneDisplayPicker.isHittable { return }
      let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
      let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
      start.press(forDuration: 0.1, thenDragTo: end)
      _ = await timeZoneDisplayPicker.wait(timeout: 0.6)
    }
  }

  // MARK: - Navigation

  func openScenarios() async throws -> ScenariosSettingsPage {
    let link = try #require(
      await scrollToElement(app.buttons["scenariosNavigationLink"]),
      "Scenarios link should exist"
    )
    // The first tap on a Liquid Glass Form row can be dropped; escalate it until
    // the destination nav bar confirms the push happened.
    let pushed = await link.tap(
      untilExists: app.navigationBars["Scenarios"],
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(pushed, "Scenarios screen should appear after tapping its link")
    return ScenariosSettingsPage(app: app)
  }

  func openUnits() async throws -> UnitsSettingsPage {
    let link = try #require(
      await scrollToElement(app.buttons["unitsNavigationLink"]),
      "Units link should exist"
    )
    // The first tap on a Liquid Glass Form row can be dropped; escalate it until
    // the destination nav bar confirms the push happened.
    let pushed = await link.tap(
      untilExists: app.navigationBars["Units"],
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(pushed, "Units screen should appear after tapping its link")
    return UnitsSettingsPage(app: app)
  }

  func openTerrain() async throws -> TerrainSettingsPage {
    let link = try #require(
      await scrollToElement(app.buttons["terrainNavigationLink"]),
      "Terrain link should exist"
    )
    // The first tap on a Liquid Glass Form row can be dropped; escalate it until
    // the destination nav bar confirms the push happened.
    let pushed = await link.tap(
      untilExists: app.navigationBars["Terrain Data"],
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(pushed, "Terrain screen should appear after tapping its link")
    return TerrainSettingsPage(app: app)
  }
}
