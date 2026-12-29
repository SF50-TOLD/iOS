public import Foundation

/// The SF50's operating limitations, as the app's controls and warnings use them.
///
/// The performance package answers with an optional for an aircraft whose manual states no such
/// limit. The SF50's manuals state all of these but a crosswind with the flaps up.
public struct SF50Limitations: Sendable {
  private let limitations: AircraftLimitations

  /// The maximum takeoff weight.
  public var maxTakeoffWeight: Measurement<UnitMass> { stated(limitations.maxTakeoffWeight()) }

  /// The maximum landing weight.
  public var maxLandingWeight: Measurement<UnitMass> { stated(limitations.maxLandingWeight()) }

  /// The most usable fuel the airplane holds.
  public var maxFuel: Measurement<UnitVolume> { stated(limitations.maxFuel()) }

  /// The maximum operating altitude.
  public var maxEnrouteAltitude: Measurement<UnitLength> {
    stated(limitations.maxEnrouteAltitude())
  }

  init(_ limitations: AircraftLimitations) {
    self.limitations = limitations
  }

  /// The strongest tailwind approved for a takeoff or landing.
  public func maxTailwind(for operation: Operation) -> Measurement<UnitSpeed> {
    stated(limitations.maxTailwind(operation.phase))
  }

  /// The strongest crosswind demonstrated with the flaps set, or `nil` where the manual gives none.
  public func demonstratedCrosswind(for flapSetting: FlapSetting) -> Measurement<UnitSpeed>? {
    limitations.demonstratedCrosswind(choices: flapSetting.choices)
  }

  /// The coldest and hottest temperatures approved for a takeoff or landing.
  public func temperatures(for operation: Operation) -> ClosedRange<Measurement<UnitTemperature>> {
    let coldest = stated(limitations.minTemperature(operation.phase)),
      hottest = stated(limitations.maxTemperature(operation.phase))
    return coldest...hottest
  }

  private func stated<Limit>(_ limit: Limit?, _ name: StaticString = #function) -> Limit {
    guard let limit else { preconditionFailure("The SF50 data states no \(name)") }
    return limit
  }
}
