import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class WeatherPickerPage: BasePage {

  // MARK: - Fields

  var windDirectionField: XCUIElement { app.textFields["windDirectionField"] }
  var windSpeedField: XCUIElement { app.textFields["windSpeedField"] }
  var tempField: XCUIElement { app.textFields["tempField"] }
  var altimeterField: XCUIElement { app.textFields["altimeterField"] }

  // MARK: - Actions

  /// Reveals the editable weather form by cancelling any in-progress fetch.
  ///
  /// ``WeatherPicker`` hides the customize form behind a loading indicator until
  /// the weather fetch settles; that fetch can stall under simulator network
  /// conditions, so cancel it to surface the fields the tests drive.
  func dismissInProgressLoad() async {
    if windDirectionField.exists { return }
    let cancelButton = app.buttons["cancelWeatherUpdateButton"]
    if await cancelButton.wait(timeout: ScaledTimeouts.scaled(3)) {
      cancelButton.forceTap()
    }
    _ = await windDirectionField.wait(timeout: ScaledTimeouts.scaled(10))
  }

  func setWindDirection(_ value: String) async throws {
    let field = try #require(
      await scrollToElement(windDirectionField),
      "Wind direction field should be accessible"
    )
    await field.enter(value, app: app)
  }

  func setWindSpeed(_ value: String) async throws {
    let field = try #require(
      await scrollToElement(windSpeedField),
      "Wind speed field should be accessible"
    )
    await field.enter(value, app: app)
  }

  func setTemperature(_ value: String) async throws {
    let field = try #require(
      await scrollToElement(tempField),
      "Temperature field should be accessible"
    )
    await field.enter(value, app: app)
  }

  func setAltimeter(_ value: String) async throws {
    let field = try #require(
      await scrollToElement(altimeterField),
      "Altimeter field should be accessible"
    )
    await field.enter(value, app: app)
  }

  func setWeather(
    windDirection: String,
    windSpeed: String,
    temperature: String,
    altimeter: String
  ) async throws {
    try await setWindDirection(windDirection)
    try await setWindSpeed(windSpeed)
    try await setTemperature(temperature)
    try await setAltimeter(altimeter)
  }

  func goBack() async {
    await dismissKeyboard()
    await tapBackButton()
  }
}
