import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class NOTAMPage: BasePage {

  // MARK: - Elements

  var distanceField: XCUIElement { app.textFields["distanceField"] }
  var obstacleHeightField: XCUIElement { app.textFields["obstacleHeightField"] }
  var obstacleDistanceField: XCUIElement { app.textFields["obstacleDistanceField"] }
  var contaminationTypePicker: XCUIElement { app.buttons["contaminationTypePicker"] }
  var contaminationDepthSlider: XCUIElement { app.sliders["contaminationDepthSlider"] }
  var rwyCCSlider: XCUIElement { app.sliders["rwyCCSlider"] }
  var fillFromNOTAMButton: XCUIElement { app.buttons["fillFromNOTAMButton"].firstMatch }
  var fillBanner: XCUIElement { app.otherElements["fillBanner"] }

  // MARK: - Runway Shortening

  func setRunwayShortening(_ value: String) async throws {
    try #require(await distanceField.wait(timeout: 2), "Distance field should exist")
    await distanceField.enter(value, app: app)
    await dismissKeyboard()
  }

  // MARK: - Obstacle (Takeoff)

  func setObstacleHeight(_ value: String) async throws {
    try #require(await obstacleHeightField.wait(timeout: 2), "Obstacle height field should exist")
    await obstacleHeightField.enter(value, app: app)
  }

  func setObstacleDistance(_ value: String) async throws {
    try #require(
      await obstacleDistanceField.wait(timeout: 2),
      "Obstacle distance field should exist"
    )
    await obstacleDistanceField.enter(value, app: app)
  }

  // MARK: - Contamination (Landing)

  func selectContamination(_ type: String) async throws {
    if await contaminationTypePicker.wait(timeout: 2) {
      await ensureHittable(contaminationTypePicker)
      let option = app.buttons[type]
      // Opening the picker is a single tap that iPad/Liquid Glass can drop,
      // leaving the menu closed; escalate the tap until the option appears.
      let opened = await contaminationTypePicker.tap(
        untilExists: option,
        using: XCUIElement.TapStrategy.escalating
      )
      try #require(
        opened,
        "Contamination option \"\(type)\" should appear after opening the picker"
      )
      forceTap(option)
    }
  }

  func adjustContaminationDepth(to normalizedPosition: CGFloat) async {
    if await contaminationDepthSlider.wait(timeout: 2) {
      contaminationDepthSlider.adjust(toNormalizedSliderPosition: normalizedPosition)
    }
  }

  // MARK: - Filling In

  /// Fills the editor in from the first downloaded NOTAM that can fill it.
  func fillFromFirstProposal() async throws {
    try #require(
      await fillFromNOTAMButton.wait(timeout: 5),
      "A downloaded NOTAM should offer to fill the editor in"
    )
    await ensureHittable(fillFromNOTAMButton)
    forceTap(fillFromNOTAMButton)
  }

  // MARK: - Actions

  func clearAllNOTAMs() async throws {
    let clearButton = app.buttons["clearNOTAMsButton"]
    try #require(await clearButton.wait(timeout: 2), "Clear NOTAMs button should exist")
    await ensureHittable(clearButton)
    forceTap(clearButton)
  }

  func goBack() async {
    await tapBackButton()
  }
}
