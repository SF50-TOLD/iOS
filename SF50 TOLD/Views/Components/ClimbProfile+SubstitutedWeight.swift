import Foundation
import SF50_Shared

extension ClimbProfile {

  /// The charted weight whose figures stand in for a lighter aircraft's, or `nil` where the figures
  /// are for the aircraft's own weight.
  ///
  /// Only the tabular model substitutes figures; the regression model extrapolates to the weight.
  func substitutedWeight(for profile: ProfileType) -> Measurement<UnitMass>? {
    guard case .belowLightest(let chartedLb) = uncoveredWeight(for: profile),
      dataPoints.contains(where: { $0.climbData(for: profile).gradientFtPerNM.isSubstituted })
    else { return nil }
    return .init(value: chartedLb, unit: .pounds)
  }
}

extension Value {

  /// Whether the figure is one the model held at the edge of its data.
  fileprivate var isSubstituted: Bool { nominal == nil && nominalOrClamped != nil }
}
