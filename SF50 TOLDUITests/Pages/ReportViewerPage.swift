import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class ReportViewerPage: BasePage {

  private let title: String

  init(app: XCUIApplication, title: String) {
    self.title = title
    super.init(app: app)
  }

  func isDisplayed() async -> Bool {
    await app.navigationBars[title].wait(timeout: 10)
  }

  /// Whether the report itself rendered, rather than just the sheet around it.
  ///
  /// The navigation bar appears whether or not the web view drew anything, so this looks for a
  /// heading from inside the document.
  func showsReportContent() async -> Bool {
    await app.webViews.staticTexts["Available Runways"].wait(timeout: 15)
  }

  func dismiss() throws {
    let closeButton = app.buttons["closeReportButton"]
    try #require(closeButton.exists, "Close button should be present in report viewer")
    forceTap(closeButton)
  }
}
