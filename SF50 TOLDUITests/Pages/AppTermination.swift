import Testing
import XCUIAutomation

/// Quits the app a test launched once the test ends, so the next test starts from a device with no
/// app of this one's running.
nonisolated struct AppTermination: SuiteTrait, TestTrait, TestScoping {
  var isRecursive: Bool { true }

  @concurrent
  func provideScope(
    for _: Test,
    testCase: Test.Case?,
    performing function: @concurrent @Sendable () async throws -> Void
  ) async throws {
    guard testCase != nil else {
      try await function()
      return
    }
    do {
      try await function()
    } catch {
      await terminateApp()
      throw error
    }
    await terminateApp()
  }

  @MainActor
  private func terminateApp() {
    AppLauncher.app.terminate()
  }
}

nonisolated extension Trait where Self == AppTermination {
  /// Quits the app each test launched once the test ends.
  static var terminatingApp: Self { Self() }
}
