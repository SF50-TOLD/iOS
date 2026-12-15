import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class RunwayMapPage: BasePage {

  func isDisplayed(runway: String) async -> Bool {
    await app.navigationBars["Runway \(runway)"].wait(timeout: 5)
  }

  func goBack() async {
    await tapBackButton()
  }
}
