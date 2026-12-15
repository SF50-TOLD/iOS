import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class TakeoffAdjustmentsPage: BasePage {

  func hasGroundRunSection() async -> Bool {
    await app.staticTexts["Ground Run"].wait()
  }

  func hasTotalDistanceSection() async -> Bool {
    await app.staticTexts["Total Distance"].wait()
  }

  func goBack() async {
    await tapBackButton()
  }
}
