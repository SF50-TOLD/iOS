import Foundation
import Testing
import XCUIAutomation
import XCUIPromoKit
import XCUITestKit

/// Plays the App Store preview's script while `promokit record aspen` films the simulator.
///
/// A G2 out of Aspen's runway 33 and back into runway 15: the load typed in, the takeoff distance it
/// gives, the LINDZ departure over the terrain, then the landing distance and its ground run on the
/// map. The take keeps each stretch worth showing and files it under the scene
/// `promo/storyboard.json` frames. Outside `promokit record`, the test is cancelled.
@MainActor
@Suite(.terminatesApp)
struct `Preview recording` {
  private static let tapLanding: TimeInterval = 0.3,
    tapSettle: TimeInterval = 0.8,
    tabSettle: TimeInterval = 1.2,
    resultsHold: TimeInterval = 3.0,
    chartSettle: TimeInterval = 3.0,
    chartHold: TimeInterval = 3.0,
    mapSettle: TimeInterval = 3.0,
    mapHold: TimeInterval = 3.0

  /// How far each scroll drags the form, as a fraction of its height.
  private static let resultsScroll = 0.55

  private static let payload = "530", takeoffFuel = "212", landingFuel = "75"

  /// How long the Apple Intelligence banner takes to dismiss itself.
  private static let bannerDismissal: Duration = .seconds(30)

  /// A pilot's steady typing on the number pad.
  private static let fuelCadence = TypingCadence(interval: 0.18, jitter: 0.25, seed: 33)

  private let app = XCUIApplication()
  private let take: PromoTake

  private var form: XCUIElement { app.collectionViews.firstMatch }

  init() throws {
    take = try PromoTake(app: app, tapLanding: Self.tapLanding)
  }

  @Test(.tags(.promo))
  func `records the preview`() async throws {
    app.launchArguments = PromoLaunch(flags: XCUIApplication.captureLaunchArguments).arguments
    app.launch()

    try await setUpOpeningShot()
    try take.startRolling()

    await take.scene("load") { await typeTakeoffFuel() }
    try await take.scene("takeoff") { try await revealResult("takeoffDistanceValue") }
    try await take.scene("climb") { try await flyLINDZ() }
    try await take.scene("landing") {
      await showTab("Landing")
      try await revealResult("landingDistanceValue")
    }
    try await take.scene("map") { try await showLandingMap() }

    try take.finish()
  }

  // MARK: - Off camera

  /// Downloads what the app needs, fills in the landing, and leaves the takeoff waiting for its fuel
  /// at the top of its form.
  private func setUpOpeningShot() async throws {
    // wait for the Apple Intelligence banner to self-dismiss
    try await Task.sleep(for: Self.bannerDismissal)

    try await app.completeWelcome()
    try await app.downloadNorthAmericaTerrain()

    app.tapTab("Landing")
    try await app.enterLoad(payload: Self.payload, fuel: Self.landingFuel)
    try await app.selectAspen(runway: "15")
    try await loadLandingMap()
    app.scrollToTop()

    app.tapTab("Takeoff")
    try await app.selectAspen(runway: "33")
    try await app.enterLoad(payload: Self.payload, fuel: Self.takeoffFuel)
    await clearFuel()
    app.scrollToTop()
  }

  /// Empties the fuel field, so the opening shot types it in.
  private func clearFuel() async {
    await app.textFields["fuelField"].firstMatch.clearAndType(
      "",
      app: app,
      replacingSelection: true,
      verifying: false,
      doneButtonIdentifier: XCUIElement.numericFieldDoneButton
    )
  }

  /// Opens the landing map and goes back, so its satellite imagery is cached before the map scene
  /// films it.
  private func loadLandingMap() async throws {
    try await bringOnScreen(app.buttons["showLandingMapButton"]).forceTap()
    try await Task.sleep(for: .seconds(Self.mapSettle))
    app.goBack()
  }

  /// Brings an element on screen between kept stretches, where the scrolling is never seen.
  private func bringOnScreen(_ element: XCUIElement) async throws -> XCUIElement {
    if await element.wait(timeout: 2), element.isHittable { return element }
    return try #require(await form.makeVisible(element: element), "\(element) should be reachable")
  }

  // MARK: - Scenes

  private func typeTakeoffFuel() async {
    let fuelField = app.textFields["fuelField"].firstMatch
    await take.type(
      Self.takeoffFuel,
      into: fuelField,
      cadence: Self.fuelCadence,
      settle: Self.tapSettle
    )
    await take.tap(app.buttons[XCUIElement.numericFieldDoneButton], settle: Self.tapSettle)
  }

  /// Scrolls the form up to a result and holds on it.
  private func revealResult(_ identifier: String) async throws {
    let result = app.staticTexts[identifier]
    if !(result.exists && result.isHittable) {
      await take.scroll(form, by: Self.resultsScroll, speed: .slow, rest: 0.3)
    }
    try #require(result.isHittable, "\(identifier) should be on screen")
    await take.hold(Self.resultsHold)
  }

  /// Opens the climb profile, switches it from a runway-heading climb to the LINDZ departure, and
  /// brings the whole terrain chart into view.
  private func flyLINDZ() async throws {
    let showClimb = try await bringOnScreen(app.buttons["showClimbProfileButton"])
    let climbNavBar = app.navigationBars["Climb Profile"], tapPoint = showClimb.frame.center
    await take.keepTail(settle: Self.tabSettle) {
      // The link sits just above the tab bar and ignores a plain synthesized tap.
      await tapAndEnsureNavigation(element: showClimb, expectedElement: climbNavBar)
      take.noteTap(at: tapPoint)
      try? await Task.sleep(for: .seconds(Self.tabSettle))
    }

    let typePicker = app.descendants(matching: .any)["departureTypePicker"].firstMatch
    let procedure = app.buttons["Procedure"]
    try #require(await typePicker.wait(timeout: 10), "Departure type picker should appear")
    await take.openAndHold(typePicker, revealing: procedure, for: Self.tapSettle)
    await take.tap(procedure, settle: Self.chartSettle)

    let chart = app.descendants(matching: .any)["terrainProfileChart"].firstMatch
    try #require(await chart.wait(timeout: 30), "Terrain chart should appear")
    await take.keep { app.scrollIntoFullView(chart) }
    await take.hold(Self.chartHold)
  }

  private func showTab(_ tab: String) async {
    await take.tap(app.buttons[tab].firstMatch, settle: Self.tabSettle)
  }

  private func showLandingMap() async throws {
    let showMap = try await bringOnScreen(app.buttons["showLandingMapButton"])
    await take.tap(showMap, settle: Self.mapSettle)
    await take.hold(Self.mapHold)
  }
}

extension CGRect {
  fileprivate var center: CGPoint { CGPoint(x: midX, y: midY) }
}
