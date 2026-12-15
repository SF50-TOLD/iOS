import Foundation
import Testing
import XCUIAutomation

final class LandingAdjustmentsPage: BasePage {

  func hasGroundRunSection() -> Bool {
    app.staticTexts["Ground Run"].exists
  }

  func hasTotalDistanceSection() -> Bool {
    app.staticTexts["Total Distance"].exists
  }

  func goBack() async {
    await tapBackButton()
  }
}
