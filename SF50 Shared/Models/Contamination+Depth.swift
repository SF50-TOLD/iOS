public import Foundation

extension Contamination {
  /// The shallowest and deepest contaminant depths the AFM’s water and slush tables print.
  ///
  /// The tabular model answers between these depths and nowhere else.
  public static let shallowestTabulatedDepth = Measurement(value: 0.125, unit: UnitLength.inches),
    deepestTabulatedDepth = Measurement(value: 0.5, unit: UnitLength.inches)
}
