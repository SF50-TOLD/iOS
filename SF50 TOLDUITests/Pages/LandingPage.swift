import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class LandingPage: BasePage {

  // MARK: - Elements

  var payloadField: XCUIElement { app.textFields["payloadField"].firstMatch }
  var fuelField: XCUIElement { app.textFields["fuelField"].firstMatch }
  var flapsButton: XCUIElement {
    app.buttons.matching(NSPredicate(format: "label CONTAINS 'Flaps'")).firstMatch
  }
  var VREFAdditiveField: XCUIElement { app.textFields["VREFAdditiveField"] }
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

  var VREFValue: String {
    get async {
      let element = await scrollToElement(app.staticTexts["VREFValue"])
      return element?.label ?? ""
    }
  }

  var landingGroundRunValue: Double? {
    get async {
      let element = await scrollToElement(app.staticTexts["landingGroundRunValue"])
      guard let element else { return nil }
      return extractNumericValue(from: element.label)
    }
  }

  var landingDistanceValue: Double? {
    get async {
      let element = await scrollToElement(app.staticTexts["landingDistanceValue"])
      guard let element else { return nil }
      return extractNumericValue(from: element.label)
    }
  }

  var goAroundClimbGradient: String {
    get async {
      let element = await scrollToElement(app.staticTexts["goAroundClimbGradientValue"])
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

  func selectFlaps(_ flapSetting: String) async throws {
    let resultValue = app.staticTexts["landingDistanceValue"]
    let previousDistance = await scrollToElement(resultValue)?.label ?? ""
    app.performanceInputs.swipeDown()
    let button = try #require(await scrollToElement(flapsButton), "Flaps button should exist")
    let option = app.buttons[flapSetting]
    // Opening the menu is a single tap that Liquid Glass can drop, leaving the
    // menu closed; escalate the tap until the option appears.
    let opened = await button.tap(
      untilExists: option,
      using: XCUIElement.TapStrategy.escalating
    )
    try #require(opened, "Flaps option \"\(flapSetting)\" should appear after opening the menu")
    forceTap(option)
    // Wait for the asynchronous recalculation to update the landing distance.
    await scrollToElement(resultValue)
    _ = await waitForLabelChange(resultValue, from: previousDistance, timeout: 2)
  }

  func setVREFAdditive(_ value: String) async throws {
    app.scrollToTop()
    let field = try #require(
      await scrollToElement(VREFAdditiveField),
      "VREF additive field should be accessible"
    )
    await field.enter(value, app: app)
    await dismissKeyboard()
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
    let anyRunwayRow = app.buttons.matching(
      NSPredicate(format: "identifier BEGINSWITH 'runwayRow-'")
    ).firstMatch
    await tapAndEnsureNavigation(element: selector, expectedElement: anyRunwayRow)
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
      expectedElement: app.buttons["clearNOTAMsButton"]
    )
    return NOTAMPage(app: app)
  }

  func openReport() async throws -> ReportViewerPage {
    let reportButton = try #require(
      await scrollToElement(app.buttons["generateLandingReportButton"]),
      "Report button should be accessible"
    )
    await tapAndEnsureNavigation(
      element: reportButton,
      expectedElement: app.navigationBars["Landing Report"]
    )
    return ReportViewerPage(app: app, title: "Landing Report")
  }

  func openGoAroundProfile() async throws -> GoAroundProfilePage {
    let button = try #require(
      await scrollToElement(app.buttons["showGoAroundProfileButton"]),
      "Show Go-Around button should be accessible"
    )
    try #require(button.isEnabled, "Show Go-Around button should be enabled")
    forceTap(button)
    return GoAroundProfilePage(app: app)
  }

  func openAdjustments() async throws -> LandingAdjustmentsPage {
    let link = try #require(
      await scrollToElement(
        app.descendants(matching: .any)["landingAdjustmentsLink"].firstMatch
      ),
      "Landing adjustments link should be accessible"
    )
    await tapAndEnsureNavigation(
      element: link,
      expectedElement: app.navigationBars["Landing Adjustments"]
    )
    return LandingAdjustmentsPage(app: app)
  }

  func openLandingMap() async throws -> RunwayMapPage {
    let button = try #require(
      await scrollToElement(app.buttons["showLandingMapButton"]),
      "Show Landing Map button should be accessible"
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
