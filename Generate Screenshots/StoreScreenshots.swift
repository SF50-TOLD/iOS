import Foundation
import Testing
import XCUIAutomation
import XCUIPromoKit
import XCUITestKit

/// Captures the stills `promo/storyboard.json` sets as App Store screenshots and cuts the
/// creative assets from. `promokit stills` runs it; anywhere else, the test is cancelled.
///
/// A G2 out of Aspen's runway 33 and back into runway 15: the aircraft setup, the takeoff's
/// weather, results and report, the climb along LINDZ1 over the terrain, then the landing's results
/// and its ground run on the map, and the enroute climb.
@MainActor
@Suite(.terminatesApp)
struct `Store screenshots` {
  private static let bannerDismissal: Duration = .seconds(30),
    chartSettle: Duration = .seconds(2),
    mapSettle: Duration = .seconds(2)

  init() throws {
    if ProcessInfo.processInfo.environment[PromoStill.directoryVariable] == nil {
      try Test.cancel("Only `promokit stills` captures the App Store stills.")
    }
  }

  @Test(.tags(.promo))
  func `captures the stills`() async throws {
    let app = XCUIApplication()
    app.launchArguments = PromoLaunch(flags: XCUIApplication.captureLaunchArguments).arguments
    app.launch()

    // wait for the Apple Intelligence banner to self-dismiss
    try await Task.sleep(for: Self.bannerDismissal)

    try await app.completeWelcome { try capture(.aircraftSetup) }
    try await app.downloadNorthAmericaTerrain()

    app.tapTab("Takeoff")
    try await app.enterLoad(payload: "530", fuel: "212")
    try await app.selectAspen(runway: "33")
    try await captureWeather(in: app)
    try await captureResults(.takeoff, through: "vxClimbRateValue", in: app)
    try await captureTakeoffReport(in: app)
    try await captureClimbProfile(in: app)

    app.tapTab("Landing")
    try await app.enterLoad(payload: "530", fuel: "75")
    try await app.selectAspen(runway: "15")
    try await captureResults(.landing, through: "goAroundClimbGradientValue", in: app)
    try await captureLandingMap(in: app)

    app.tapTab("Climb")
    try capture(.enrouteClimb)
  }

  private func capture(_ shot: Shot, of element: XCUIElement? = nil) throws {
    try PromoStill.capture(shot.rawValue, of: element)
  }

  /// Opens the takeoff's weather from the top of the form, captures it, and goes back.
  private func captureWeather(in app: XCUIApplication) async throws {
    app.scrollToTop()
    let weatherSelector = try #require(
      await app.performanceInputs.makeVisible(element: app.buttons["weatherSelector"]),
      "Weather selector should be reachable"
    )

    // The Liquid Glass bar can swallow the tap that presents the picker.
    await tapAndEnsureNavigation(
      element: weatherSelector,
      expectedElement: app.textFields["windDirectionField"].firstMatch
    )
    try capture(.weather)
    app.goBack()
  }

  /// Scrolls the form until its last result is on screen, then captures it.
  ///
  /// - Parameters:
  ///   - shot: The still to capture.
  ///   - lastResult: The identifier of the result the performance section ends with.
  ///   - app: The app under test.
  private func captureResults(
    _ shot: Shot,
    through lastResult: String,
    in app: XCUIApplication
  ) async throws {
    try #require(
      await app.performanceResults.makeVisible(element: app.staticTexts[lastResult]) != nil,
      "\(lastResult) should be reachable"
    )
    try capture(shot)
  }

  /// Presents the takeoff report, captures it once its web view shows text, and dismisses it.
  private func captureTakeoffReport(in app: XCUIApplication) async throws {
    let reportButton = try #require(
      await app.performanceResults.makeVisible(
        element: app.buttons["generateTakeoffReportButton"]
      ),
      "Generate takeoff report button should be reachable"
    )
    await tapAndEnsureNavigation(element: reportButton, expectedElement: app.webViews.firstMatch)
    try #require(
      await app.webViews.firstMatch.staticTexts.firstMatch.wait(timeout: 30),
      "Takeoff report should render"
    )
    try capture(.takeoffReport)

    // The report's web view swallows a swipe down, so the sheet is closed through its Close button.
    let closeButton = app.buttons["closeReportButton"].firstMatch
    if await closeButton.wait(timeout: 5) { closeButton.forceTap() }
    try #require(
      await app.webViews.firstMatch.waitUntilGone(timeout: 10),
      "Takeoff report should close"
    )
  }

  /// Opens the climb profile on the LINDZ departure with its weather layers, and captures the
  /// screen and the terrain chart on its own.
  private func captureClimbProfile(in app: XCUIApplication) async throws {
    let showClimb = try #require(
      await app.performanceResults.makeVisible(
        element: app.buttons["showClimbProfileButton"]
      ),
      "Show Climb should be reachable"
    )

    // The link sits just above the tab bar and ignores a plain synthesized tap.
    await tapAndEnsureNavigation(
      element: showClimb,
      expectedElement: app.navigationBars["Climb Profile"]
    )

    await app.selectLINDZDeparture()
    let chart = app.descendants(matching: .any)["terrainProfileChart"].firstMatch
    try #require(await chart.wait(timeout: 30), "Terrain chart should appear")
    await app.showWeatherLayers()
    app.scrollIntoFullView(chart)
    try await Task.sleep(for: Self.chartSettle)

    try capture(.climbProfile)
    try capture(.climbChart, of: chart)
    app.goBack()
  }

  /// Shows the landing's ground run on a satellite map of the runway, captures it, and goes back.
  private func captureLandingMap(in app: XCUIApplication) async throws {
    let showMap = try #require(
      await app.performanceResults.makeVisible(
        element: app.buttons["showLandingMapButton"]
      ),
      "Show landing map should be reachable"
    )
    try #require(showMap.isEnabled, "Runway 15 should have threshold coordinates to map")
    showMap.forceTap()
    try await Task.sleep(for: Self.mapSettle)

    try capture(.landingMap)
    app.goBack()
  }

  /// The stills `promo/storyboard.json` captions and the creative assets crop.
  private enum Shot: String {
    case aircraftSetup = "aircraft-setup"
    case weather
    case takeoff
    case takeoffReport = "takeoff-report"
    case climbProfile = "climb-profile"
    case climbChart = "climb-chart"
    case landing
    case landingMap = "landing-map"
    case enrouteClimb = "enroute-climb"
  }
}
