import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class TabBarPage: BasePage {

  func goToTakeoff() async -> TakeoffPage {
    await switchToTab("Takeoff")
    return TakeoffPage(app: app)
  }

  func goToLanding() async -> LandingPage {
    await switchToTab("Landing")
    return LandingPage(app: app)
  }

  func goToClimb() async -> ClimbPage {
    await switchToTab("Climb")
    return ClimbPage(app: app)
  }

  func goToSettings() async -> SettingsPage {
    await switchToTab("Settings")
    return SettingsPage(app: app)
  }

  func goToAbout() async -> AboutPage {
    await switchToTab("About")
    return AboutPage(app: app)
  }

  /// Select a tab, retrying until it reports selected. On iOS 26 the first tap
  /// after a sheet or menu dismissal is absorbed by the dismissing overlay, so a
  /// single `tapTab` can silently leave the previous tab showing.
  private func switchToTab(_ name: String) async {
    // A keyboard left up by the previous screen (e.g. the airport-picker search)
    // covers the tab bar, so every tap on the tab is swallowed; dismiss it first.
    if app.keyboards.firstMatch.exists {
      await app.dismissKeyboardStable(doneButtonIdentifier: XCUIElement.numericFieldDoneButton)
    }
    await tapUntilSelected(app.tabButton(name))
  }
}
