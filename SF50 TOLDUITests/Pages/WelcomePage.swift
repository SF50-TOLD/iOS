import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class WelcomePage: BasePage {

  var modelPicker: XCUIElement { app.segmentedControls["modelPicker"] }
  var emptyWeightField: XCUIElement { app.textFields["emptyWeightField"] }
  var continueButton: XCUIElement { app.buttons["continueButton"] }
  var thrustScheduleToggle: XCUIElement { app.switches["updatedThrustScheduleToggle"] }

  /// Defers the nav-data loader if it is up. The loader and the welcome screen take each other's
  /// place, so a welcome screen already showing means there is no loader to wait for.
  func handleDatabaseLoaderIfNeeded() async {
    let deferButton = app.buttons["deferDataButton"]
    if !continueButton.exists, await deferButton.wait(timeout: 2) {
      forceTap(deferButton)
    }
  }

  /// Waits for the welcome screen to be fully loaded before interacting.

  func waitForReady() async throws {
    try #require(await continueButton.wait(timeout: 5), "Welcome screen should be fully loaded")
  }

  func selectModel(_ model: String) async throws {
    try #require(await modelPicker.wait(timeout: 5), "Model picker should be accessible")
    let button = modelPicker.buttons[model]
    try #require(await button.wait(timeout: 2), "\(model) button should exist in picker")
    await ensureHittable(button)
    await tapUntilSelected(button)
  }

  func setEmptyWeight(_ weight: String) async throws {
    try #require(await emptyWeightField.wait(timeout: 2), "Empty weight field should be accessible")
    await emptyWeightField.enter(weight, app: app)
  }

  func toggleThrustSchedule() async throws {
    try #require(await thrustScheduleToggle.wait(timeout: 2), "Thrust schedule toggle should exist")
    await ensureHittable(thrustScheduleToggle)
    forceTap(thrustScheduleToggle)
  }

  func tapContinue() async throws -> TabBarPage {
    // Dismiss keyboard if visible so continue button is tappable
    if app.keyboards.count > 0 {  // swiftlint:disable:this empty_count
      app.swipeDown()
    }
    try #require(await continueButton.wait(timeout: 5), "Continue button should be tappable")
    await ensureHittable(continueButton)
    await tapAndEnsureNavigation(
      element: continueButton,
      expectedElement: app.textFields["payloadField"].firstMatch
    )

    // If the data loader appears after setup, defer it. It takes the tab view's place, so it
    // cannot be up while the payload field is.
    let payloadField = app.textFields["payloadField"].firstMatch
    let deferButton = app.buttons["deferDataButton"]
    if !payloadField.exists, await deferButton.wait(timeout: 3) {
      forceTap(deferButton)
    }

    try #require(await payloadField.wait(timeout: 10), "Payload field should appear after setup")
    return TabBarPage(app: app)
  }

  /// Taps Continue when the nav-data loader is expected to gate entry, landing
  /// on the consent screen rather than the main tab view.
  func tapContinueExpectingConsent() async throws -> LoadingConsentPage {
    if app.keyboards.count > 0 {  // swiftlint:disable:this empty_count
      app.swipeDown()
    }
    try #require(await continueButton.wait(timeout: 5), "Continue button should be tappable")
    await ensureHittable(continueButton)
    await tapAndEnsureNavigation(
      element: continueButton,
      expectedElement: app.buttons["downloadDataButton"]
    )
    return LoadingConsentPage(app: app)
  }
}
