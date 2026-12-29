public import Foundation

/// How the airplane is loaded and configured for a takeoff or landing.
public struct Configuration: Sendable, Hashable {
  /// The airplane's gross weight.
  public var weight: Measurement<UnitMass>

  /// The flap setting.
  public var flapSetting: FlapSetting

  /// The weight without fuel, where it is to be checked against its limit.
  public var zeroFuelWeight: Measurement<UnitMass>?

  /// The fuel aboard, where it is to be checked against its limit.
  public var fuel: Measurement<UnitVolume>?

  /// Creates a configuration.
  ///
  /// - Parameters:
  ///   - weight: The airplane's gross weight.
  ///   - flapSetting: The flap setting.
  ///   - zeroFuelWeight: The weight without fuel, or `nil` not to check it.
  ///   - fuel: The fuel aboard, or `nil` not to check it.
  public init(
    weight: Measurement<UnitMass>,
    flapSetting: FlapSetting,
    zeroFuelWeight: Measurement<UnitMass>? = nil,
    fuel: Measurement<UnitVolume>? = nil
  ) {
    self.weight = weight
    self.flapSetting = flapSetting
    self.zeroFuelWeight = zeroFuelWeight
    self.fuel = fuel
  }

  /// The configuration as the performance models take it for a leg.
  ///
  /// The SF50's takeoff data is for one flap setting and has no axis to choose it on.
  func loadout(for operation: Operation) -> Loadout {
    .init(
      weight: weight,
      choices: operation == .landing ? flapSetting.choices : [:],
      zeroFuelWeight: zeroFuelWeight,
      fuel: fuel.map { .volume($0) }
    )
  }
}

extension RunwayRequest {
  /// A takeoff or landing on a runway in the condition its NOTAM reports.
  public init(
    _ operation: Operation,
    on runway: RunwayInput,
    conditions: Conditions,
    configuration: Configuration
  ) {
    self.init(
      conditions: conditions,
      loadout: configuration.loadout(for: operation),
      runway: runway
    )
  }
}
