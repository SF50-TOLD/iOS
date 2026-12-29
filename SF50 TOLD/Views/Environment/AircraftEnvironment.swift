import SF50_Shared
import SwiftUI

// MARK: - Environment

private struct AircraftKey: EnvironmentKey {
  static let defaultValue = SF50Variant.g2(updatedThrustSchedule: false)
}

extension EnvironmentValues {
  /// The current aircraft for the view hierarchy.
  ///
  /// This provides the effective aircraft, accounting for legacy
  /// `updatedThrustSchedule` settings when `aircraft` is not explicitly set.
  var aircraft: SF50Variant {
    get { self[AircraftKey.self] }
    set { self[AircraftKey.self] = newValue }
  }
}
