import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

enum WeatherMode: String {
  case ISA = "WEATHER-ISA"
  case NWS = "WEATHER-NWS"
  case error = "WEATHER-ERROR"
}

struct AppLauncher {
  /// The one proxy every test launches through, so the trait that ends a test can quit the app.
  static let app = XCUIApplication()

  var weatherMode: WeatherMode = .ISA
  var useRegressionModel: Bool = false
  var skipScenarioSeeding: Bool = false
  var staleNavData: Bool = false
  var favoriteAirportIDs: [String] = []
  /// Serves NOTAMs the formatted-report parsers read, so the NOTAM editor can be filled in.
  var readableNOTAMs: Bool = false

  func launch() async -> WelcomePage {
    let app = Self.app
    var args = [
      "UI-TESTING",
      weatherMode.rawValue,
      "-AppleKeyboardAutocorrection", "NO",
      "-AppleKeyboardPrediction", "NO"
    ]
    if useRegressionModel {
      args.append("USE-REGRESSION-MODEL")
    }
    if skipScenarioSeeding {
      args.append("SKIP-SCENARIO-SEEDING")
    }
    if staleNavData {
      args.append("STALE-NAV-DATA")
    }
    if readableNOTAMs {
      args.append("READABLE-NOTAMS")
    }
    if !favoriteAirportIDs.isEmpty {
      args.append("FAVORITE-AIRPORTS=\(favoriteAirportIDs.joined(separator: ","))")
    }
    app.launchArguments = args
    await app.launchAndWaitUntilReady { $0.windows.firstMatch }

    return WelcomePage(app: app)
  }

  func launchAndCompleteSetup(
    emptyWeight: String,
    model: String = "G1"
  ) async throws -> TabBarPage {
    let welcome = await launch()
    await welcome.handleDatabaseLoaderIfNeeded()
    try await welcome.waitForReady()
    try await welcome.selectModel(model)
    try await welcome.setEmptyWeight(emptyWeight)
    return try await welcome.tapContinue()
  }
}
