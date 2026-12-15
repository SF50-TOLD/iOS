import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class ClimbProfilePage: ProfilePage {

  /// Picks a weather field to draw behind the profile.
  ///
  /// - Parameter layer: The field's menu label, e.g. `"Temperature"`.
  func selectWeatherLayer(_ layer: String) async throws {
    guard await openWeatherMenu("weatherLayerPicker") else { return }

    let option = app.buttons[layer].firstMatch
    try #require(await option.wait(timeout: 5), "“\(layer)” should be offered")
    forceTap(option)
  }

  /// Turns the along-track wind barbs on or off.
  func setWindBarbs(_ isOn: Bool) async throws {
    guard await openWeatherMenu("windBarbsPicker") else { return }

    let segment = isOn ? "On" : "Off"
    let option = app.buttons[segment].firstMatch
    try #require(await option.wait(timeout: 5), "“\(segment)” should be offered")
    forceTap(option)
  }
}
