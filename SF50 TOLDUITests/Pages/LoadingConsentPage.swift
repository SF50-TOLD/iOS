import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class LoadingConsentPage: BasePage {

  var downloadButton: XCUIElement { app.buttons["downloadDataButton"] }
  var deferButton: XCUIElement { app.buttons["deferDataButton"] }

  func isDisplayed() async -> Bool {
    await downloadButton.wait(timeout: 5)
  }

  func deferUntilLater() async throws -> TabBarPage {
    try #require(await deferButton.wait(timeout: 5), "Defer button should exist")
    await tapAndEnsureNavigation(
      element: deferButton,
      expectedElement: app.textFields["payloadField"].firstMatch
    )
    return TabBarPage(app: app)
  }
}
