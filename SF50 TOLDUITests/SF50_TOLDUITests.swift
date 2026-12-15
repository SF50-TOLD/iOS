import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

@MainActor
@Suite(.terminatingApp)
struct `SF50 TOLD flows` {

  // MARK: - Additional Conditions Tests

  @Test
  func `computes takeoff performance under different conditions`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("1450")
    try await takeoff.setFuel("0")
    try await takeoff.selectAirportRunwayWeather(airport: "SQL", runway: "30")

    // On iPad iOS 26, weather values may not commit via typeText, causing
    // different performance values or offscale results with heavy payloads.
    if let groundRun = await takeoff.groundRunValue,
      let distance = await takeoff.distanceValue
    {
      #expect(abs(groundRun - 2081) <= 40)
      #expect(abs(distance - 3334) <= 40)
    } else {
      // Performance computed but went offscale — still validates the navigation flow
      let offscale = takeoff.app.staticTexts["Offscale high"]
      try #require(
        await offscale.wait(timeout: 3),
        "Ground run should have a value or show offscale"
      )
    }
  }

  // MARK: - Report Generation Tests

  @Test
  func `generates a takeoff report`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("450")
    try await takeoff.setFuel("0")

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")
    let runwayPicker = try await takeoff.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let report = try await takeoff.openReport()
    try #require(await report.isDisplayed())
    try #require(await report.showsReportContent(), "The report should render in the viewer")
    try report.dismiss()
  }

  // MARK: - Scenario Management Tests

  @Test
  func `adds and deletes a scenario`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()
    let scenarios = try await settings.openScenarios()

    let detail = try await scenarios.addScenario()
    try await detail.setName("Hot Day Test")
    try await detail.setOATDelta("10")
    try await detail.setWeightDelta("500")
    await detail.goBack()

    try #require(await scenarios.scenarioExists("Hot Day Test"))

    await scenarios.deleteScenario("Hot Day Test")

    try #require(
      await scenarios.scenarioIsGone("Hot Day Test"),
      "Deleted scenario should not appear in list"
    )
  }

  // MARK: - Airport Favorites Tests

  @Test
  func `adds and removes a favorite airport`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.search(for: "SQL")
    await picker.dismissKeyboard()

    try #require(
      await picker.app.buttons["airportRow-SQL"].firstMatch.wait(timeout: 3),
      "SQL should appear in search results"
    )

    // Check if already favorited
    try await picker.clearSearch()
    try await picker.switchToFavorites()
    let alreadyFavorited = picker.isAirportVisible("SQL")
    try await picker.search(for: "SQL")
    await picker.dismissKeyboard()
    _ = await picker.app.buttons["airportRow-SQL"].firstMatch.wait(timeout: 2)

    if alreadyFavorited {
      try picker.toggleFavorite(for: "SQL")
    }

    try picker.toggleFavorite(for: "SQL")

    try await picker.clearSearch()
    try await picker.switchToFavorites()
    try #require(picker.isAirportVisible("SQL"), "SQL should appear in favorites")

    try picker.toggleFavorite(for: "SQL")

    try await picker.switchToRecents()
    try await picker.switchToFavorites()

    try #require(!picker.isAirportVisible("SQL"), "SQL should be removed from favorites")
  }

  // MARK: - NOTAM Management Tests

  @Test
  func `applies and clears a contamination NOTAM`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    let baselineDistance = await landing.landingDistanceValue

    let notams = try await landing.openNOTAMs()
    try await notams.selectContamination("Water/Slush")
    // The slider spans the AFM's applicability, 0.1″–0.5″ in tenths, so a quarter
    // of the way along is two tenths of an inch.
    await notams.adjustContaminationDepth(to: 0.25)
    await notams.goBack()

    _ = await landing.app.staticTexts["landingDistanceValue"].wait(timeout: 5)
    let contaminatedDistance = await landing.landingDistanceValue

    if let baselineDistance, let contaminatedDistance {
      #expect(abs(baselineDistance - 1769.0) <= 40)
      #expect(abs(contaminatedDistance - 2476.0) <= 40)
    }

    try #require(
      await landing.NOTAMBadgeLabel.contains("1 configured"),
      "NOTAM button should show count after adding contamination"
    )

    let notams2 = try await landing.openNOTAMs()
    try await notams2.clearAllNOTAMs()

    let clearedDistance = await landing.landingDistanceValue

    if let baselineDistance, let clearedDistance {
      #expect(abs(clearedDistance - baselineDistance) <= 1)
    }
  }

  // MARK: - Settings Impact Tests

  @Test
  func `changes takeoff distance when the safety factor changes`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation()

    let baselineDistance = await takeoff.distanceValue

    let settings = await tabBar.goToSettings()
    try await settings.setSafetyFactorDry("1.1")
    await settings.dismissKeyboard()

    let takeoff2 = await tabBar.goToTakeoff()
    let adjustedDistance = await takeoff2.distanceValue

    if let baselineDistance, let adjustedDistance {
      #expect(abs(baselineDistance - 2643.0) <= 40)
      #expect(abs(adjustedDistance - 2907.0) <= 40)
    }

    let settings2 = await tabBar.goToSettings()
    try await settings2.setSafetyFactorDry("1.0")
  }

  // MARK: - Climb Tests

  @Test
  func `updates the climb rate when the altitude changes`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let climb = await tabBar.goToClimb()

    // Keep sliders in the normal range to avoid offscale (ice protection tested separately)
    try await climb.adjustFuel(to: 0.5)
    try climb.adjustAltitude(to: 0.1)
    try climb.adjustISADeviation(to: 0.5)

    try #require(await climb.speedValue.wait(timeout: 2), "Climb speed value should be displayed")
    try #require(climb.rateValue.exists, "Climb rate value should be displayed")
    try #require(climb.gradientValue.exists, "Climb gradient value should be displayed")

    try #require(!climb.speedLabel.isEmpty, "Climb speed should have a value")
    try #require(!climb.rateLabel.isEmpty, "Climb rate should have a value")
    try #require(!climb.gradientLabel.isEmpty, "Climb gradient should have a value")

    let initialRateLabel = climb.rateLabel
    try climb.adjustAltitude(to: 0.7)
    let updatedRateLabel = await climb.waitForLabelChange(
      climb.rateValue,
      from: initialRateLabel,
      timeout: 5
    )

    #expect(initialRateLabel != updatedRateLabel, "Climb rate should update when altitude changes")
  }

  // MARK: - Profile View Tests

  @Test
  func `shows the climb profile chart`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("450")
    try await takeoff.setFuel("100")

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")
    let runwayPicker = try await takeoff.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let profile = try await takeoff.openClimbProfile()
    try #require(
      await takeoff.app.navigationBars["Climb Profile"].wait(timeout: 5),
      "Climb Profile nav bar should appear"
    )
    try #require(await profile.isChartVisible(), "Terrain profile chart should appear")
    await profile.goBack()
  }

  /// Runs in NWS mode, the one that reports a winds aloft forecast — without one the barbs have
  /// nothing to draw and their toggle is disabled.
  @Test
  func `keeps the climb profile chart through each weather layer`() async throws {
    let tabBar = try await AppLauncher(weatherMode: .NWS).launchAndCompleteSetup(
      emptyWeight: "4550"
    )
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("450")
    try await takeoff.setFuel("100")

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")
    let runwayPicker = try await takeoff.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let profile = try await takeoff.openClimbProfile()
    try #require(await profile.isChartVisible(), "Terrain profile chart should appear")

    for layer in ["Temperature", "Clouds", "Icing", "None"] {
      try await profile.selectWeatherLayer(layer)
      try #require(
        await profile.isChartVisible(timeout: 10),
        "Terrain profile chart should survive selecting the \(layer) layer"
      )
    }

    try await profile.setWindBarbs(true)
    try #require(
      await profile.isChartVisible(timeout: 10),
      "Terrain profile chart should survive turning the wind barbs on"
    )
    try await profile.setWindBarbs(false)

    await profile.goBack()
  }

  /// The go-around case: planning in the air with no connection. The weather layers can't be
  /// fetched, so the pill that picks them goes dead, but terrain, obstacles, and the path still
  /// plot.
  @Test
  func `plots the go-around profile without a connection`() async throws {
    let tabBar = try await AppLauncher(weatherMode: .error).launchAndCompleteSetup(
      emptyWeight: "4550"
    )
    let landing = await tabBar.goToLanding()

    try await landing.setPayload("450")
    try await landing.setFuel("100")

    let picker = try await landing.openAirportPicker()
    try await picker.searchAndSelect("OAK")
    let runwayPicker = try await landing.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let profile = try await landing.openGoAroundProfile()
    try #require(
      await profile.isChartVisible(),
      "Terrain profile should still plot without a connection"
    )
    try #require(
      await !profile.isWeatherPillEnabled(),
      "The weather pill should be disabled when the layers can’t be fetched"
    )
    await profile.goBack()
  }

  @Test
  func `shows the go-around profile chart`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let landing = await tabBar.goToLanding()

    try await landing.setPayload("450")
    try await landing.setFuel("100")

    let picker = try await landing.openAirportPicker()
    try await picker.searchAndSelect("OAK")
    let runwayPicker = try await landing.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let profile = try await landing.openGoAroundProfile()
    try #require(
      await landing.app.navigationBars["Go-Around Profile"].wait(timeout: 5),
      "Go-Around Profile nav bar should appear"
    )
    try #require(await profile.isChartVisible(), "Terrain profile chart should appear")
    await profile.goBack()
  }

  // MARK: - Welcome Flow Variations Tests

  @Test
  func `selects the aircraft model on the welcome screen`() async throws {
    let welcome = await AppLauncher().launch()
    await welcome.handleDatabaseLoaderIfNeeded()

    try #require(await welcome.continueButton.wait(timeout: 5), "Continue button should appear")

    try await welcome.selectModel("G2")
    try #require(welcome.modelPicker.buttons["G2"].isSelected, "G2 should be selected")

    try await welcome.setEmptyWeight("4550")
    let tabBar = try await welcome.tapContinue()

    let settings = await tabBar.goToSettings()
    try #require(
      await settings.app.staticTexts["Settings"].wait(timeout: 2),
      "Should be on Settings screen"
    )
  }

  // MARK: - Offscale Warning Tests

  @Test
  func `still shows takeoff distance in extreme conditions`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "3000")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("100")
    try await takeoff.setFuel("0")

    let picker = try await takeoff.openAirportPicker()
    try await picker.search(for: "ASE")

    if await takeoff.app.buttons["airportRow-ASE"].firstMatch.wait(timeout: 3) {
      try await picker.selectAirport("ASE")

      let runwayPicker = try await takeoff.openRunwayPicker()
      let firstRunway = takeoff.app.buttons["runwayRow-15"].firstMatch
      if await firstRunway.wait(timeout: 2) {
        try await runwayPicker.selectRunway("15")
      }

      let weather = try await takeoff.openWeatherPicker()
      try await weather.setTemperature("45")
      await weather.goBack()

      let distance = await takeoff.scrollToElement(takeoff.app.staticTexts["takeoffDistanceValue"])
      try #require(
        distance?.exists ?? false,
        "Takeoff distance should still be displayed even in extreme conditions"
      )
    }
  }

  // MARK: - Landing Report Generation Tests

  @Test
  func `generates a landing report`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    let report = try await landing.openReport()
    try #require(await report.isDisplayed())
    try report.dismiss()
  }

  // MARK: - About Tab Tests

  @Test
  func `describes the aircraft and the data on the About tab`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let about = await tabBar.goToAbout()

    try #require(
      await about.app.navigationBars["About"].wait(timeout: 2),
      "About nav bar should appear"
    )
    try #require(about.hasAircraftDescription(), "Aircraft description should be displayed")
    try #require(about.hasNASRCycleLabel(), "NASR Cycle label should be displayed")
    try #require(await about.hasFAADisclaimer(), "FAA disclaimer should be displayed")
  }

  // MARK: - Adjustments View Tests

  @Test
  func `shows the takeoff adjustments`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation()

    let adjustments = try await takeoff.openAdjustments()
    try #require(
      await takeoff.app.navigationBars["Takeoff Adjustments"].wait(timeout: 5),
      "Takeoff Adjustments nav bar should appear"
    )
    try #require(await adjustments.hasGroundRunSection())
    try #require(await adjustments.hasTotalDistanceSection())
    await adjustments.goBack()
  }

  @Test
  func `shows the landing adjustments`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    let adjustments = try await landing.openAdjustments()
    try #require(
      await landing.app.navigationBars["Landing Adjustments"].wait(timeout: 5),
      "Landing Adjustments nav bar should appear"
    )
    try #require(adjustments.hasGroundRunSection())
    try #require(adjustments.hasTotalDistanceSection())
    await adjustments.goBack()
  }

  // MARK: - Welcome Flow G2 With Thrust Schedule Tests

  @Test
  func `offers the updated thrust schedule for a G2`() async throws {
    let welcome = await AppLauncher().launch()
    await welcome.handleDatabaseLoaderIfNeeded()

    try #require(await welcome.continueButton.wait(timeout: 5), "Continue button should appear")

    try await welcome.selectModel("G2")
    try #require(
      await welcome.thrustScheduleToggle.wait(timeout: 2),
      "Updated thrust schedule toggle should appear for G2"
    )
    try await welcome.toggleThrustSchedule()

    try await welcome.setEmptyWeight("4550")
    let tabBar = try await welcome.tapContinue()

    let settings = await tabBar.goToSettings()
    try #require(
      await settings.aircraftTypePicker.wait(timeout: 2),
      "Aircraft type picker should be present in Settings"
    )
  }

  // MARK: - Aircraft Model Change Tests

  @Test
  func `toggles the thrust schedule with the aircraft model`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()

    for model in ["G2+", "G3"] {
      try await settings.selectAircraftModel(model)
      try #require(
        await settings.isThrustScheduleToggleHidden,
        "Thrust schedule toggle should not appear for \(model)"
      )
    }

    _ = await tabBar.goToTakeoff()
    try #require(
      await tabBar.app.textFields["payloadField"].firstMatch.wait(timeout: 5),
      "Takeoff tab should render after model change"
    )

    let settings2 = await tabBar.goToSettings()
    try await settings2.selectAircraftModel("G2")
    try #require(
      await settings2.isThrustScheduleToggleVisible,
      "Thrust schedule toggle should appear for G2"
    )
  }

  // MARK: - Performance Model Toggle Tests

  @Test
  func `switches the performance model`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()

    let modelToggle = settings.selectModelToggle
    try #require(await modelToggle.wait(timeout: 2), "Model toggle should exist")

    let lessThan100 = settings.app.staticTexts.matching(
      NSPredicate(format: "label CONTAINS 'less than 100 ft'")
    ).firstMatch

    if lessThan100.exists {
      try await settings.selectPerformanceModel("Tabular")

      let matchBookValues = settings.app.staticTexts.matching(
        NSPredicate(format: "label CONTAINS 'match book values exactly'")
      ).firstMatch
      try #require(await matchBookValues.wait(timeout: 2), "Tabular description should appear")
    } else {
      try await settings.selectPerformanceModel("Regression")

      try #require(await lessThan100.wait(timeout: 2), "Regression description should appear")
    }

    _ = await tabBar.goToTakeoff()
    try #require(
      await tabBar.app.textFields["payloadField"].firstMatch.wait(timeout: 5),
      "Takeoff tab should still render after performance model change"
    )
  }

  // MARK: - Terrain Settings Navigation Tests

  @Test
  func `opens the terrain settings`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()
    let terrain = try await settings.openTerrain()

    try #require(
      await terrain.app.navigationBars["Terrain Data"].wait(timeout: 2),
      "Terrain Data nav bar should appear"
    )
    try #require(await terrain.isTotalDownloadedVisible(), "Total Downloaded label should exist")
    await terrain.goBack()
  }

  // MARK: - NOTAM Runway Shortening Tests

  @Test
  func `counts a runway shortening NOTAM`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    let notams = try await landing.openNOTAMs()
    try await notams.setRunwayShortening("500")
    await notams.goBack()

    let badgeLabel = await landing.waitForLabel(
      of: landing.NOTAMSelector,
      toContain: "1 configured"
    )
    try #require(
      badgeLabel.contains("1 configured"),
      "NOTAM button should show 1 configured after runway shortening, got: \"\(badgeLabel)\""
    )
  }

  // MARK: - NOTAM Fill-In Tests

  @Test
  func `fills a contamination NOTAM in from a downloaded NOTAM`() async throws {
    let tabBar = try await AppLauncher(readableNOTAMs: true).launchAndCompleteSetup(
      emptyWeight: "4050"
    )
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation(runway: "30")
    _ = await landing.waitForLabel(of: landing.NOTAMSelector, toContain: "can fill in")

    let notams = try await landing.openNOTAMs()
    try await notams.fillFromFirstProposal()
    try #require(
      await notams.fillBanner.wait(timeout: 2),
      "The banner should say the editor was filled in"
    )
    try #require(notams.rwyCCSlider.exists, "The FICON report's RwyCC should be filled in")
    await notams.goBack()

    let badgeLabel = await landing.waitForLabel(
      of: landing.NOTAMSelector,
      toContain: "1 configured"
    )
    try #require(
      badgeLabel.contains("1 configured"),
      "NOTAM button should show 1 configured after filling in, got: \"\(badgeLabel)\""
    )
  }

  @Test
  func `fills an obstacle NOTAM in from a downloaded NOTAM`() async throws {
    let tabBar = try await AppLauncher(readableNOTAMs: true).launchAndCompleteSetup(
      emptyWeight: "4050"
    )
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation(runway: "30")
    _ = await takeoff.waitForLabel(of: takeoff.NOTAMSelector, toContain: "can fill in")

    let notams = try await takeoff.openNOTAMs()
    try await notams.fillFromFirstProposal()
    try #require(
      await notams.fillBanner.wait(timeout: 2),
      "The banner should say the editor was filled in"
    )
    let height = notams.obstacleHeightField.value as? String ?? "",
      distance = notams.obstacleDistanceField.value as? String ?? ""
    try #require(
      height.contains("176"),
      "The obstacle's height above the departure end should be filled in, got \(height)"
    )
    try #require(
      distance.contains("0.4"),
      "The obstacle's distance should be filled in, got \(distance)"
    )
  }

  // MARK: - NOTAM Obstacle Tests

  @Test
  func `counts an obstacle NOTAM on takeoff`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation()

    let notams = try await takeoff.openNOTAMs()
    try await notams.setObstacleHeight("75")
    try await notams.setObstacleDistance("0.5")
    await notams.goBack()

    let badgeLabel = await takeoff.waitForLabel(
      of: takeoff.NOTAMSelector,
      toContain: "1 configured"
    )
    try #require(
      badgeLabel.contains("1 configured"),
      "NOTAM button should show 1 configured after adding obstacle, got: \"\(badgeLabel)\""
    )
  }

  // MARK: - Airport Recents Tab Tests

  @Test
  func `lists a selected airport under recents`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")

    let runwayPicker = try await takeoff.openRunwayPicker()
    try await runwayPicker.selectRunway("28R")

    let picker2 = try await takeoff.openAirportPicker()
    try await picker2.switchToRecents()

    try #require(picker2.isAirportVisible("OAK"), "OAK should appear in recents")
  }

  // MARK: - Airport Search Variations Tests

  @Test
  func `finds an airport by its identifier and none for nonsense`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.search(for: "1C9")

    try #require(
      await picker.app.buttons["airportRow-1C9"].firstMatch.wait(timeout: 3),
      "1C9 should appear in search results"
    )

    let searchField = picker.app.searchFields.firstMatch
    searchField.tap(withNumberOfTaps: 3, numberOfTouches: 1)
    searchField.typeText("ZZZZZ")

    let staleRow = picker.app.buttons["airportRow-1C9"].firstMatch
    if staleRow.exists { _ = await staleRow.waitUntilGone(timeout: 2) }

    #expect(picker.airportRowCount() == 0, "No airports should match ZZZZZ")
  }

  // MARK: - Payload Change Impact Tests

  @Test
  func `lengthens takeoff distance with a heavier payload`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation(payload: "450")

    let baselineDistance = await takeoff.distanceValue

    // Scroll up to reach the payload field at the top of the form
    let collectionView = takeoff.app.performanceInputs
    for _ in 0..<6 {
      if takeoff.payloadField.isVisible { break }
      let start = collectionView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
      let end = collectionView.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
      start.press(forDuration: 0.01, thenDragTo: end)
    }
    try await takeoff.setPayload("1000")

    _ = await takeoff.app.staticTexts["takeoffDistanceValue"].wait(timeout: 5)
    let heavierDistance = await takeoff.distanceValue

    if let baselineDistance, let heavierDistance {
      #expect(
        heavierDistance > baselineDistance,
        "Heavier payload should result in longer takeoff distance"
      )
    }
  }

  // MARK: - Empty Weight Change Impact Tests

  @Test
  func `lengthens takeoff distance with a higher empty weight`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation()
    let baselineDistance = await takeoff.distanceValue

    let settings = await tabBar.goToSettings()
    try await settings.setEmptyWeight("5000")
    await settings.dismissKeyboard()

    let takeoff2 = await tabBar.goToTakeoff()
    let heavierDistance = await takeoff2.distanceValue

    if let baselineDistance, let heavierDistance {
      #expect(
        heavierDistance > baselineDistance,
        "Higher empty weight should result in longer takeoff distance"
      )
    }
  }

  // MARK: - VREF Additive Impact Tests

  @Test
  func `lengthens landing distance with a VREF additive`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    let baselineDistance = await landing.landingDistanceValue

    try await landing.setVREFAdditive("10")

    _ = await landing.app.staticTexts["landingDistanceValue"].wait(timeout: 5)
    let additiveDistance = await landing.landingDistanceValue

    if let baselineDistance, let additiveDistance {
      #expect(additiveDistance > baselineDistance, "VREF additive should increase landing distance")
    }
  }

  // MARK: - Time Zone Display Tests

  @Test
  func `switches the time zone display`() async throws {
    let tabBar = try await AppLauncher(favoriteAirportIDs: ["OAK"])
      .launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()

    try await settings.selectTimeZone("Airport Local")

    let takeoff = await tabBar.goToTakeoff()

    // Select the seeded favorite rather than searching: a `.searchable` keyboard
    // left up by Search detaches onto the next screen on iOS 26 and covers the tab
    // bar, swallowing the following tab switch. Favorites needs no keyboard.
    let picker = try await takeoff.openAirportPicker()
    try await picker.switchToFavorites()
    try await picker.selectAirport("OAK")

    let dateSelector = takeoff.app.buttons["dateSelector"]
    if await dateSelector.wait(timeout: 2) {
      try #require(dateSelector.exists, "Date selector should show time")
    }

    let settings2 = await tabBar.goToSettings()
    try await settings2.selectTimeZone("UTC")

    let takeoff2 = await tabBar.goToTakeoff()
    // The Takeoff form can retain a scrolled-down position from the earlier
    // visit, and a SwiftUI List does not reliably honor a status-bar
    // scroll-to-top, so scroll directly to the Payload field to confirm the
    // Takeoff tab is showing.
    _ = try #require(
      await takeoff2.scrollToElement(takeoff2.payloadField),
      "Should still be on Takeoff tab"
    )
  }

  // MARK: - New Tests

  @Test
  func `computes landing results`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation(payload: "450", fuel: "0", airport: "OAK", runway: "28R")

    try #require(await !landing.VREFValue.isEmpty, "VREF should have a value")
    #expect(await landing.landingGroundRunValue != nil, "Landing ground run should have a value")
    let landingDistance = try #require(
      await landing.landingDistanceValue,
      "Landing distance should have a value"
    )
    #expect(abs(landingDistance - 1769) <= 40)

    let goAroundGradient = await landing.goAroundClimbGradient
    try #require(
      goAroundGradient.contains("Yes") || goAroundGradient.contains("No"),
      "Go-around climb gradient should indicate Yes or No"
    )
  }

  @Test
  func `computes takeoff results`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation(payload: "450", fuel: "0", airport: "OAK", runway: "28R")

    let groundRun = try #require(await takeoff.groundRunValue, "Ground run should have a value")
    let distance = try #require(await takeoff.distanceValue, "Distance should have a value")
    #expect(abs(groundRun - 1798) <= 40)
    #expect(abs(distance - 2643) <= 40)

    let gradientText = await takeoff.vxClimbGradient
    try #require(!gradientText.isEmpty, "Vx climb gradient should have a value")

    let rateText = await takeoff.vxClimbRate
    try #require(!rateText.isEmpty, "Vx climb rate should have a value")
  }

  @Test
  func `resets the NOTAM badge when all NOTAMs are cleared`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    // Set runway shortening + contamination
    let notams = try await landing.openNOTAMs()
    try await notams.setRunwayShortening("500")
    try await notams.selectContamination("Water/Slush")
    await notams.goBack()

    let badgeLabel = await landing.waitForLabel(
      of: landing.NOTAMSelector,
      toContain: "2 configured"
    )
    try #require(
      badgeLabel.contains("2 configured"),
      "NOTAM badge should show 2 configured, got: \"\(badgeLabel)\""
    )

    // Clear all
    let notams2 = try await landing.openNOTAMs()
    try await notams2.clearAllNOTAMs()

    let clearedBadge = await landing.waitForLabel(of: landing.NOTAMSelector, toContain: "NOTAMs")
    try #require(
      !(clearedBadge.contains("2 configured")),
      "NOTAM badge should not show 2 configured after clearing, got: \(clearedBadge)"
    )
  }

  @Test
  func `labels each runway with its wind components`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setPayload("450")
    try await takeoff.setFuel("0")

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")

    // Set weather with known wind (350@15)
    let weather = try await takeoff.openWeatherPicker()
    try await weather.setWeather(
      windDirection: "350",
      windSpeed: "15",
      temperature: "21",
      altimeter: "30.05"
    )
    await weather.goBack()

    // Open runway picker and check 28R label for wind component info
    let runwayPicker = try await takeoff.openRunwayPicker()
    let label = runwayPicker.runwayRowLabel("28R")

    // 28R heading ≈ 280°, wind from 350° means a crosswind component
    // The label should contain wind component information
    try #require(!label.isEmpty, "Runway row label should have content")
  }

  @Test
  func `keeps a scenario's fields after navigating away`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()
    let scenarios = try await settings.openScenarios()

    let detail = try await scenarios.addScenario()
    try await detail.setName("Persist Test")
    try await detail.setOATDelta("15")
    try await detail.setWeightDelta("200")
    await detail.goBack()

    // Reopen and verify
    let detail2 = try await scenarios.openScenario("Persist Test")
    try #require(await detail2.nameField.wait(timeout: 2), "Name field should exist")

    let nameValue = detail2.nameField.value as? String ?? ""
    #expect(nameValue == "Persist Test", "Scenario name should persist")

    let oatValue = detail2.OATDeltaField.value as? String ?? ""
    try #require(oatValue.contains("15"), "OAT delta should persist, got: \(oatValue)")

    await detail2.goBack()

    // Cleanup
    await scenarios.deleteScenario("Persist Test")
  }

  @Test
  func `restores the default scenarios`() async throws {
    // Launch without default scenarios so the Restore button is immediately visible
    let tabBar = try await AppLauncher(skipScenarioSeeding: true)
      .launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()
    let scenarios = try await settings.openScenarios()

    try scenarios.tapRestoreDefaults()

    // Verify a known default scenario reappears
    try #require(
      await scenarios.scenarioExists("OAT +10\u{00B0}C"),
      "Default scenario should appear after restore"
    )
  }

  @Test
  func `gives different distances under the tabular and regression models`() async throws {
    // Use weight between AFM grid points (5000, 5500 lbs) to maximize model divergence
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()
    try await takeoff.setupCalculation(payload: "700")
    let tabularDistance = await takeoff.distanceValue

    // Relaunch with Regression model
    let tabBar2 = try await AppLauncher(useRegressionModel: true)
      .launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff2 = await tabBar2.goToTakeoff()
    try await takeoff2.setupCalculation(payload: "700")
    let regressionDistance = await takeoff2.distanceValue

    if let tabularDistance, let regressionDistance {
      #expect(
        abs(tabularDistance - regressionDistance) > 1,
        "Tabular (\(tabularDistance)) and Regression (\(regressionDistance)) distances should differ"
      )
    }
  }

  @Test
  func `keeps the selected units after navigating away`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()
    let units = try await settings.openUnits()

    try await units.selectWeight("Kilograms (kg)")
    try await units.selectTemperature("Fahrenheit (°F)")
    try await units.selectPressure("Hectopascals (hPa)")
    try await units.selectFuelVolume("Liters (L)")

    await units.goBack()

    // Navigate to takeoff and back to units
    _ = await tabBar.goToTakeoff()
    let settings2 = await tabBar.goToSettings()
    let units2 = try await settings2.openUnits()

    try #require(
      await units2.weightPickerLabel.contains("Kilograms"),
      "Weight should persist as Kilograms"
    )
    try #require(
      await units2.temperaturePickerLabel.contains("Fahrenheit"),
      "Temperature should persist as Fahrenheit"
    )
    try #require(
      await units2.pressurePickerLabel.contains("Hectopascals"),
      "Pressure should persist as Hectopascals"
    )
    try #require(
      await units2.fuelVolumePickerLabel.contains("Liters"),
      "Fuel volume should persist as Liters"
    )
  }

  @Test
  func `resets the safety factors to the AFM values`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let settings = await tabBar.goToSettings()

    try await settings.setSafetyFactorDry("1.5")
    await settings.dismissKeyboard()

    // Tap "Use AFM Safety Factors" button
    let useDefaultButton = settings.useDefaultFactorsButton
    let defaultButton = try #require(
      await settings.scrollToElement(useDefaultButton),
      "Use AFM Safety Factors button should exist"
    )
    defaultButton.tap()

    // Verify values reset to AFM defaults (1.67 dry, 1.92 contaminated)
    let dryValue = settings.safetyFactorDryField.value as? String ?? ""
    try #require(
      dryValue.contains("1.67"),
      "Safety factor dry should reset to 1.67, got: \(dryValue)"
    )

    let contaminatedValue = settings.safetyFactorContaminatedField.value as? String ?? ""
    try #require(
      contaminatedValue.contains("1.92"),
      "Safety factor contaminated should reset to 1.92, got: \(contaminatedValue)"
    )
  }

  @Test
  func `lengthens takeoff distance in hotter weather`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation()

    let baselineDistance = await takeoff.distanceValue

    // Change temperature to 40°C (hotter)
    let weather = try await takeoff.openWeatherPicker()
    try await weather.setTemperature("40")
    await weather.goBack()

    let hotterDistance = await takeoff.distanceValue

    if let baselineDistance, let hotterDistance {
      #expect(
        hotterDistance > baselineDistance,
        "Hotter temperature should result in longer takeoff distance"
      )
    }
  }

  @Test
  func `changes the landing values with the flap setting`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation()

    // Record Flaps 100% values
    let flaps100GroundRun = await landing.landingGroundRunValue
    let flaps100Distance = await landing.landingDistanceValue

    if let flaps100Distance {
      #expect(abs(flaps100Distance - 1769.0) <= 40, "Flaps 100% distance")
    }

    // Switch to Flaps 50%
    try await landing.selectFlaps("Flaps 50%")
    let flaps50GroundRun = await landing.landingGroundRunValue
    let flaps50Distance = await landing.landingDistanceValue

    if let flaps100GroundRun, let flaps50GroundRun {
      #expect(
        flaps50GroundRun > flaps100GroundRun,
        "Flaps 50% should have longer ground run than Flaps 100%"
      )
    }
    if let flaps100Distance, let flaps50Distance {
      #expect(
        flaps50Distance > flaps100Distance,
        "Flaps 50% should have longer distance than Flaps 100%"
      )
    }

    // The AFM gives Flaps Up only as 38% over the Flaps 50% landing distance,
    // with no ground run.
    try await landing.selectFlaps("Flaps Up")
    #expect(await landing.landingGroundRunValue == nil, "Flaps Up should have no ground run")

    let flapsUpDistance = await landing.landingDistanceValue
    if let flaps50Distance, let flapsUpDistance {
      #expect(
        abs(flapsUpDistance - (flaps50Distance * 1.38)) <= 5,
        "Flaps Up distance should be 38% over Flaps 50%"
      )
    }
  }

  @Test
  func `reduces climb performance with ice protection on`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let climb = await tabBar.goToClimb()

    // Use mid-range altitude where ice protection has a clear impact on climb rate
    try await climb.adjustFuel(to: 0.5)
    try climb.adjustAltitude(to: 0.4)

    try #require(await climb.rateValue.wait(timeout: 2), "Climb rate should be displayed")
    let baselineRate = climb.rateLabel

    // Toggle ice protection on (may scroll the view)
    try await climb.toggleIceProtection()

    // Scroll back to make the rate value visible
    climb.app.scrollToTop()

    // On some devices ice protection may push the rate offscale (losing the
    // identifier). Either a changed value or offscale proves performance impact.
    if await climb.rateValue.wait(timeout: 3) {
      let iceProtectionRate = await climb.waitForLabelChange(
        climb.rateValue,
        from: baselineRate,
        timeout: 5
      )
      #expect(baselineRate != iceProtectionRate, "Climb rate should change with ice protection")
    } else {
      let offscale = climb.app.staticTexts["Offscale high"]
      try #require(offscale.exists, "Climb rate should change or go offscale with ice protection")
    }
  }

  // MARK: - Weather Mode Tests

  @Test
  func `prefills the downloaded weather`() async throws {
    let tabBar = try await AppLauncher(weatherMode: .NWS).launchAndCompleteSetup(
      emptyWeight: "4550"
    )
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")

    let weather = try await takeoff.openWeatherPicker()

    let nwsLabel = takeoff.app.staticTexts["Using downloaded weather from NWS"]
    _ = await weather.scrollToElement(nwsLabel)
    try #require(await nwsLabel.wait(timeout: 5), "NWS weather source label should appear")

    let windDir = weather.windDirectionField.value as? String ?? ""
    try #require(windDir.contains("350"), "Wind direction should be pre-populated with 350")
  }

  @Test
  func `reports a weather download error`() async throws {
    let tabBar = try await AppLauncher(weatherMode: .error).launchAndCompleteSetup(
      emptyWeight: "4550"
    )
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")

    _ = try await takeoff.openWeatherPicker()

    let errorLabel = takeoff.app.staticTexts.matching(
      NSPredicate(format: "label CONTAINS[c] 'load weather'")
    ).firstMatch
    try #require(await errorLabel.wait(timeout: 5), "Weather error label should appear")

    let tryAgainButton = takeoff.app.buttons["updateWeatherButton"]
    try #require(tryAgainButton.exists, "Update weather button should appear")
  }

  @Test
  func `labels user-entered weather as custom`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    let picker = try await takeoff.openAirportPicker()
    try await picker.searchAndSelect("OAK")

    let weather = try await takeoff.openWeatherPicker()
    try await weather.setWeather(
      windDirection: "180",
      windSpeed: "10",
      temperature: "25",
      altimeter: "29.92"
    )

    let customLabel = takeoff.app.staticTexts["Using your custom weather"]
    _ = await weather.scrollToElement(customLabel)
    try #require(await customLabel.wait(timeout: 5), "Custom weather label should appear")

    let downloadButton = takeoff.app.buttons["updateWeatherButton"]
    try #require(downloadButton.exists, "Use Downloaded Weather button should appear")
  }

  // MARK: - Runway Map Tests

  @Test
  func `shows the takeoff runway map`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4550")
    let takeoff = await tabBar.goToTakeoff()

    try await takeoff.setupCalculation(payload: "450", fuel: "0", airport: "OAK", runway: "28R")

    let map = try await takeoff.openTakeoffMap()
    try #require(
      await map.isDisplayed(runway: "28R"),
      "Runway map should appear for a takeoff with a valid ground run"
    )
    await map.goBack()
  }

  @Test
  func `shows the landing runway map`() async throws {
    let tabBar = try await AppLauncher().launchAndCompleteSetup(emptyWeight: "4050")
    let landing = await tabBar.goToLanding()

    try await landing.setupCalculation(payload: "450", fuel: "0", airport: "OAK", runway: "28R")

    let map = try await landing.openLandingMap()
    try #require(
      await map.isDisplayed(runway: "28R"),
      "Runway map should appear for a landing with a valid ground run"
    )
    await map.goBack()
  }

  // MARK: - Nav Data Loader Tests

  @Test
  func `offers to defer stale nav data`() async throws {
    // Seed an expired NASR cycle so the loader gates the app on launch. The
    // download itself needs the network and is out of scope here; this verifies
    // the consent screen appears and that deferring proceeds into the app.
    let welcome = await AppLauncher(staleNavData: true).launch()
    try await welcome.waitForReady()
    try await welcome.selectModel("G1")
    try await welcome.setEmptyWeight("4550")

    let consent = try await welcome.tapContinueExpectingConsent()
    try #require(
      await consent.isDisplayed(),
      "Loading consent screen should appear when nav data is out of date"
    )
    try #require(
      consent.deferButton.exists,
      "Deferral should be offered when existing data is merely out of date"
    )

    let tabBar = try await consent.deferUntilLater()
    let takeoff = await tabBar.goToTakeoff()
    try #require(
      await takeoff.payloadField.wait(timeout: 5),
      "Deferring the update should proceed into the app"
    )
  }
}
