import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class TakeoffPage: BasePage {

  // MARK: - Elements

  var payloadField: XCUIElement { app.textFields["payloadField"].firstMatch }
  var fuelField: XCUIElement { app.textFields["fuelField"].firstMatch }
  var airportSelector: XCUIElement {
    app.descendants(matching: .any)["airportSelector"].firstMatch
  }
  var runwaySelector: XCUIElement {
    app.descendants(matching: .any)["runwaySelector"].firstMatch
  }
  var weatherSelector: XCUIElement {
    app.descendants(matching: .any)["weatherSelector"].firstMatch
  }
  var NOTAMSelector: XCUIElement {
    app.descendants(matching: .any)["NOTAMsSelector"].firstMatch
  }

  // MARK: - Result Properties

  var groundRunValue: Double? {
    get async {
      let element = await scrollToElement(app.staticTexts["takeoffGroundRunValue"].firstMatch)
      guard let element else { return nil }
      return extractNumericValue(from: element.label)
    }
  }

  var distanceValue: Double? {
    get async {
      let element = await scrollToElement(app.staticTexts["takeoffDistanceValue"].firstMatch)
      guard let element else { return nil }
      return extractNumericValue(from: element.label)
    }
  }

  var vxClimbGradient: String {
    get async {
      let element = await scrollToElement(app.staticTexts["vxClimbGradientValue"])
      return element?.label ?? ""
    }
  }

  var vxClimbRate: String {
    get async {
      let element = await scrollToElement(app.staticTexts["vxClimbRateValue"])
      return element?.label ?? ""
    }
  }

  var NOTAMBadgeLabel: String {
    get async {
      let button = await scrollToElement(NOTAMSelector)
      return button?.label ?? ""
    }
  }

  // MARK: - Loadout Actions

  func setPayload(_ value: String) async throws {
    let field = try #require(
      await scrollToElement(payloadField),
      "Payload field should be accessible"
    )
    await field.enter(value, app: app)
  }

  func setFuel(_ value: String) async throws {
    let field = try #require(await scrollToElement(fuelField), "Fuel field should be accessible")
    await field.enter(value, app: app)
  }

  // MARK: - Navigation

  func openAirportPicker() async throws -> AirportPickerPage {
    let selector = try #require(
      await scrollToElement(airportSelector),
      "Airport selector should be accessible"
    )
    await ensureHittable(selector)
    await tapAndEnsureNavigation(element: selector, expectedElement: app.airportListPicker())
    return AirportPickerPage(app: app)
  }

  func openRunwayPicker() async throws -> RunwayPickerPage {
    let selector = try #require(
      await scrollToElement(runwaySelector),
      "Runway selector should be accessible"
    )
    forceTap(selector)
    return RunwayPickerPage(app: app)
  }

  func openWeatherPicker() async throws -> WeatherPickerPage {
    app.scrollToTop()
    let selector = try #require(
      await scrollToElement(weatherSelector),
      "Weather selector should be accessible"
    )
    let windField = app.textFields["windDirectionField"].firstMatch
    await tapAndEnsureNavigation(element: selector, expectedElement: windField)
    let weatherPicker = WeatherPickerPage(app: app)
    await weatherPicker.dismissInProgressLoad()
    return weatherPicker
  }

  func openNOTAMs() async throws -> NOTAMPage {
    let selector = try #require(
      await scrollToElement(NOTAMSelector),
      "NOTAM selector should be accessible"
    )
    await tapAndEnsureNavigation(
      element: selector,
      expectedElement: app.textFields["obstacleHeightField"].firstMatch
    )
    return NOTAMPage(app: app)
  }

  func openReport() async throws -> ReportViewerPage {
    let reportButton = try #require(
      await scrollToElement(app.buttons["generateTakeoffReportButton"]),
      "Report button should be accessible"
    )
    await tapAndEnsureNavigation(
      element: reportButton,
      expectedElement: app.navigationBars["Takeoff Report"]
    )
    return ReportViewerPage(app: app, title: "Takeoff Report")
  }

  func openClimbProfile() async throws -> ClimbProfilePage {
    let button = try #require(
      await scrollToElement(app.buttons["showClimbProfileButton"]),
      "Show Climb button should be accessible"
    )
    try #require(button.isEnabled, "Show Climb button should be enabled")
    await tapAndEnsureNavigation(
      element: button,
      expectedElement: app.navigationBars["Climb Profile"]
    )
    return ClimbProfilePage(app: app)
  }

  func openAdjustments() async throws -> TakeoffAdjustmentsPage {
    let link = try #require(
      await scrollToElement(
        app.descendants(matching: .any)["takeoffAdjustmentsLink"].firstMatch
      ),
      "Takeoff adjustments link should be accessible"
    )
    forceTap(link)
    return TakeoffAdjustmentsPage(app: app)
  }

  func openTakeoffMap() async throws -> RunwayMapPage {
    let button = try #require(
      await scrollToElement(app.buttons["showTakeoffMapButton"]),
      "Show Takeoff Map button should be accessible"
    )
    forceTap(button)
    return RunwayMapPage(app: app)
  }

  // MARK: - Composites

  func selectAirportRunwayWeather(
    airport: String = "OAK",
    runway: String = "28R"
  ) async throws {
    let picker = try await openAirportPicker()
    try await picker.searchAndSelect(airport)

    let runwayPicker = try await openRunwayPicker()
    try await runwayPicker.selectRunway(runway)

    let weather = try await openWeatherPicker()
    try await weather.setWeather(
      windDirection: "350",
      windSpeed: "15",
      temperature: "21",
      altimeter: "30.05"
    )
    await weather.goBack()
  }

  func setupCalculation(
    payload: String = "450",
    fuel: String = "0",
    airport: String = "OAK",
    runway: String = "28R"
  ) async throws {
    try await setPayload(payload)
    try await setFuel(fuel)
    try await selectAirportRunwayWeather(airport: airport, runway: runway)
  }
}
