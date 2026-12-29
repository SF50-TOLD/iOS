public import Foundation
import MeasurementKit
import SwiftUI

extension PerformanceAdjustment {
  private var safetyFactorDescription: AttributedString {
    guard let multiplier else { return .init(label) }
    return .init(
      localized:
        "Safety Factor — \(multiplier, format: .number.precision(.fractionLength(2)))",
      bundle: .sharedFramework
    )
  }

  /// The adjustment in words, with what it was made for.
  ///
  /// - Parameters:
  ///   - request: The takeoff or landing the adjusted distance is for.
  ///   - VREFAdditive: What is flown above VREF.
  public func localizedDescription(for request: RunwayRequest, VREFAdditive: Measurement<UnitSpeed>)
    -> AttributedString
  {
    switch kind {
      case .headwind:
        .init(
          localized: "Headwind — \(headwind(of: request), format: .speed)",
          bundle: .sharedFramework
        )
      case .tailwind:
        .init(
          localized: "Tailwind — \(-headwind(of: request), format: .speed)",
          bundle: .sharedFramework
        )
      case .uphillSlope:
        .init(localized: "Uphill — \(slope(of: request), format: .slope)", bundle: .sharedFramework)
      case .downhillSlope:
        .init(
          localized: "Downhill — \(slope(of: request), format: .slope)",
          bundle: .sharedFramework
        )
      case .unpavedSurface: .init(localized: "Unpaved Surface", bundle: .sharedFramework)
      case .wetUnpavedSurface: .init(localized: "Wet Unpaved Surface", bundle: .sharedFramework)
      case .contamination: .init(localized: "Contamination", bundle: .sharedFramework)
      case .safetyFactor: safetyFactorDescription
      case .VREFAdditive:
        .VREF
          + .init(
            localized: " — \(VREFAdditive.asSpeed, format: .speed(plusSign: true))",
            bundle: .sharedFramework
          )
      case .airConditioner, .gradientFromRate, .other: .init(label)
    }
  }

  private func headwind(of request: RunwayRequest) -> Measurement<UnitSpeed> {
    request.runway.headwind(conditions: request.conditions).asSpeed
  }

  private func slope(of request: RunwayRequest) -> Double {
    Double(abs(request.runway.gradient))
  }
}
