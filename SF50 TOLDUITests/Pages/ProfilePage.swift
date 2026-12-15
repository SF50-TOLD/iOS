import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

/// What the climb and go-around profile screens share: the same chart, plotted from the same
/// pipeline, behind the same weather controls.
class ProfilePage: BasePage {

  func isChartVisible(timeout: TimeInterval = 30) async -> Bool {
    let chart = app.descendants(matching: .any)["terrainProfileChart"]
    return await chart.wait(timeout: timeout)
  }

  /// Opens one of the chart's weather pull-downs.
  ///
  /// - Parameter identifier: The pill's accessibility identifier.
  /// - Returns: Whether the pill was found and tapped.
  @discardableResult
  func openWeatherMenu(_ identifier: String) async -> Bool {
    guard let pill = await scrollToElement(app.descendants(matching: .any)[identifier]) else {
      Issue.record("“\(identifier)” not found")
      return false
    }
    forceTap(pill)
    return true
  }

  func goBack() async {
    await tapBackButton()
  }
}
