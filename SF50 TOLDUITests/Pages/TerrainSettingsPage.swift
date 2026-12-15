import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class TerrainSettingsPage: BasePage {

  func isTotalDownloadedVisible() async -> Bool {
    let totalDownloaded = app.descendants(matching: .any).matching(
      NSPredicate(format: "label CONTAINS 'Total Downloaded'")
    ).firstMatch
    if !totalDownloaded.exists {
      var scrollAttempts = 0
      while !totalDownloaded.exists && scrollAttempts < 10 {
        app.swipeUp()
        scrollAttempts += 1
      }
    }
    return await totalDownloaded.wait(timeout: 2)
  }

  func goBack() async {
    await tapBackButton()
  }
}
