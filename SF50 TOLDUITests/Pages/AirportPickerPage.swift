import Foundation
import Testing
import XCUIAutomation
import XCUITestKit

final class AirportPickerPage: BasePage {

  private var segmentedControl: XCUIElement { app.airportListPicker() }

  // MARK: - Tab Switching

  func switchToFavorites() async throws {
    try await selectSegment("Favorites")
  }

  func switchToRecents() async throws {
    try await selectSegment("Recents")
  }

  /// Select an airport-picker segment, retrying until it reports selected. On
  /// iOS 26 the first tap into a freshly presented sheet is absorbed by the
  /// dismissing overlay, so a single `forceTap` can silently leave the previous
  /// segment showing — and consumers read the list instantly afterward.
  private func selectSegment(_ name: String) async throws {
    try #require(await segmentedControl.wait(timeout: 5), "Airport picker should appear")
    let button = segmentedControl.buttons[name]
    await ensureHittable(button)
    await tapUntilSelected(button)
  }

  // MARK: - Actions

  func search(for query: String) async throws {
    await revealSearchField()
    let searchField = app.searchFields.firstMatch
    try #require(searchField.exists, "Search field should appear")

    // Tap the search field and wait for keyboard to gain focus
    for _ in 0..<3 {
      forceTap(searchField)
      if await app.keyboards.firstMatch.wait(timeout: 2) { break }
    }

    searchField.typeText(query)
  }

  /// Surfaces the `.searchable` text field, whose presentation depends on size class.
  ///
  /// In compact width (iPhone) the field is inline and may sit offscreen, so a
  /// swipe-up reveals it. In regular width (iPad) it collapses into a
  /// navigation-bar search button that must be tapped to expand into the field.
  private func revealSearchField() async {
    let searchField = app.searchFields.firstMatch
    if await searchField.wait(timeout: 5) { return }

    // Retry to absorb the slow Liquid Glass nav-bar settle under full-suite
    // load, during which the collapsed search button is briefly unhittable.
    for _ in 0..<3 {
      let searchButton = app.navigationBars.buttons["Search"].firstMatch
      if searchButton.exists {
        if await searchButton.waitUntilHittable(timeout: ScaledTimeouts.scaled(3)) {
          forceTap(searchButton)
        }
      } else {
        app.swipeUp()
      }
      if await searchField.wait(timeout: 3) { return }
    }
  }

  /// Empties the search field, which brings the airport lists back in place of the results.
  func clearSearch() async throws {
    let clearButton = app.searchFields.firstMatch.buttons["Clear text"]
    if clearButton.exists { forceTap(clearButton) }
    try #require(
      await segmentedControl.wait(timeout: 5),
      "Airport lists should return once the search is cleared"
    )
  }

  func selectAirport(_ identifier: String) async throws {
    let row = app.buttons["airportRow-\(identifier)"].firstMatch
    try #require(await row.wait(timeout: 3), "\(identifier) should appear in results")
    forceTap(row)
  }

  func searchAndSelect(_ identifier: String) async throws {
    try await search(for: identifier)
    try await selectAirport(identifier)
  }

  override func dismissKeyboard() async {
    let keyboardSearchButton = app.keyboards.buttons["Search"].firstMatch
    if keyboardSearchButton.exists {
      forceTap(keyboardSearchButton)
    } else {
      app.searchFields.firstMatch.typeText("\n")
    }
  }

  func toggleFavorite(for identifier: String) throws {
    let allButtons = app.buttons.matching(identifier: "airportRow-\(identifier)")
    let favoriteButton = allButtons.element(boundBy: 2)
    try #require(favoriteButton.exists, "Favorite button should exist")

    if favoriteButton.isHittable {
      favoriteButton.tap()
    } else {
      favoriteButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }
  }

  // MARK: - Queries

  func isAirportVisible(_ identifier: String) -> Bool {
    app.buttons["airportRow-\(identifier)"].exists
  }

  func airportRowCount() -> Int {
    app.buttons.matching(
      NSPredicate(format: "identifier BEGINSWITH 'airportRow-'")
    ).count
  }
}
