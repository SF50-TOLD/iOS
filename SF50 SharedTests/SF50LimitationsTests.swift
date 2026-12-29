import MeasurementKit
import Testing

@testable import SF50_Shared

@Suite
struct `Limitations of each SF50` {
  /// Reading a limit that the performance data doesn't state stops the app.
  @Test(arguments: SF50Variant.allCases)
  func `states every limit the app relies on`(variant: SF50Variant) {
    let limitations = variant.limitations

    #expect(limitations.maxLandingWeight < limitations.maxTakeoffWeight)
    #expect(limitations.maxFuel > .zero)
    #expect(limitations.maxEnrouteAltitude > .zero)
    for operation in [SF50_Shared.Operation.takeoff, .landing] {
      #expect(limitations.maxTailwind(for: operation) > .zero)
      #expect(!limitations.temperatures(for: operation).isEmpty)
    }
  }
}
