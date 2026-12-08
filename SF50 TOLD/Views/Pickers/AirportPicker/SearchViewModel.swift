import Foundation
import SF50_Shared
import Sentry
import SwiftData

@Observable
@MainActor
final class SearchViewModel: WithIdentifiableError {
  private static let debounceInterval = Duration.milliseconds(250)
  private static let minimumSearchLength = 3

  // Inputs
  var searchText = "" {
    didSet { debouncedSearch() }
  }

  var error: (any Error)?

  private let modelContext: ModelContext
  /// Opened by the first search long enough to run; every assignment to its predicate refetches.
  private var matches: ResultsObserver<Airport, Never>?
  private var appliedSearchText = ""
  private var searchTask: Task<Void, Never>?

  // Outputs
  var sortedAirports: [Airport] {
    guard let matches, !appliedSearchText.isEmpty else { return [] }
    return Airport.ranked(Array(matches.results), matching: appliedSearchText)
  }

  init(modelContext: ModelContext) {
    self.modelContext = modelContext
  }

  private func debouncedSearch() {
    searchTask?.cancel()
    searchTask = Task {
      try? await Task.sleep(for: Self.debounceInterval)
      if !Task.isCancelled { applySearchText() }
    }
  }

  private func applySearchText() {
    let searchable = searchText.count >= Self.minimumSearchLength ? searchText : ""
    guard searchable != appliedSearchText else { return }
    appliedSearchText = searchable
    if !searchable.isEmpty { search(matching: searchable) }
  }

  private func search(matching searchText: String) {
    let predicate = Airport.searchPredicate(matching: searchText)
    if let matches {
      matches.filterBy = predicate
      return
    }
    do {
      matches = try ResultsObserver(filterBy: predicate, modelContext: modelContext)
    } catch {
      SentrySDK.capture(error: error)
      self.error = error
    }
  }
}
