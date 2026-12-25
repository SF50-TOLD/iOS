import Defaults
public import Foundation
public import MeasurementKit
public import Observation
import Sentry
public import SwiftData

/// View model for en route climb performance calculations.
///
/// ``ClimbPerformanceViewModel`` provides reactive climb performance values
/// for planning cruise climbs. Unlike takeoff/landing view models, this
/// calculates en route performance at arbitrary altitudes and temperatures.
///
/// ## Inputs
///
/// - ``fuel`` - Fuel quantity (linked to takeoff fuel by default)
/// - ``altitude`` - Target altitude for climb performance
/// - ``ISADeviation`` - Temperature deviation from standard atmosphere
/// - ``iceProtection`` - Whether ice protection systems are active
///
/// ## Outputs
///
/// - ``climbSpeed`` - Recommended climb speed (KIAS)
/// - ``climbRate`` - Expected climb rate (ft/min)
/// - ``climbGradient`` - Expected climb gradient (ft/nm)
/// - ``substitutedWeight`` - The charted weight the figures are for, if not the airplane's own
///
/// ## OAT Calculation
///
/// The ``OAT`` property computes outside air temperature from altitude and
/// ISA deviation using the standard lapse rate of 1.98°C per 1000 feet.
@Observable
@MainActor
public final class ClimbPerformanceViewModel {
  // MARK: Inputs

  public var fuel: Measurement<UnitVolume> {
    didSet {
      recalculate()
    }
  }

  public var altitude: Measurement<UnitLength> {
    didSet {
      recalculate()
    }
  }

  public var ISADeviation: Measurement<UnitTemperatureDifference> {
    didSet {
      recalculate()
    }
  }

  public var OAT: Measurement<UnitTemperature> {
    ISATemperature(at: altitude).deviated(by: ISADeviation)
  }

  public var iceProtection: Bool {
    didSet {
      recalculate()
    }
  }

  // MARK: Outputs

  public private(set) var climbSpeed: Value<Measurement<UnitSpeed>>
  public private(set) var climbRate: Value<Measurement<UnitSpeed>>
  public private(set) var climbGradient: Value<Measurement<UnitSlope>>

  /// The charted weight whose climb figures stand in for a lighter airplane's, or `nil` where the
  /// figures are for the airplane's own weight.
  ///
  /// Only the tabular model substitutes figures; the regression model extrapolates to the weight.
  public private(set) var substitutedWeight: Measurement<UnitMass>?

  /// TAS from IAS using full barometric formula with ISA pressure and actual OAT.
  public var climbSpeedTAS: Value<Measurement<UnitSpeed>> {
    climbSpeed.map { IAS, uncertainty in
      let altitudeFt = altitude.converted(to: .feet).value
      let OATC = OAT.converted(to: .celsius).value
      let P = pressureAtAltitude(
        seaLevelPressurePa: standardSeaLevelPressureHPa * 100,
        altitudeM: altitudeFt * feetToMeters
      )
      let TASMultiplier = trueAirspeed(indicatedAirspeedKts: 1.0, pressurePa: P, temperatureC: OATC)
      return (IAS * TASMultiplier, uncertainty.map { $0 * TASMultiplier })
    }
  }

  /// Mach number for current climb speed
  public var climbMach: Value<Double> {
    climbSpeedTAS.flatMap { TAS in
      let OATC = OAT.converted(to: .celsius).value
      let TAS_Kts = TAS.converted(to: .knots).value
      return .value(TAS_Kts / speedOfSound(OATC: OATC))
    }
  }

  // MARK: Private

  private var cancellables: Set<Task<Void, Never>> = []

  // MARK: Initialization

  public init(container _: ModelContainer) {
    // Initialize with defaults
    fuel = Defaults[.takeoffFuel]
    altitude = .init(value: 0, unit: .feet)
    ISADeviation = .init(value: 0, unit: .celsius)  // Standard ISA conditions
    iceProtection = false

    // Initialize outputs
    climbSpeed = .notAvailable
    climbRate = .notAvailable
    climbGradient = .notAvailable

    setupObservation()
    recalculate()
  }

  // MARK: Observation

  private func setupObservation() {
    // Observe takeoff fuel changes (one-way binding)
    addTask(
      Task { [weak self] in
        for await newFuel in Defaults.updates(.takeoffFuel) {
          if Task.isCancelled { break }
          guard let self else { return }
          fuel = newFuel
          // recalculate() will be called by fuel's didSet
        }
      }
    )

    // Observe weight-related changes
    addTask(
      Task { [weak self] in
        for await (_, _, _) in Defaults.updates(
          .emptyWeight,
          .payload,
          .fuelDensity
        ) {
          if Task.isCancelled { break }
          guard let self else { return }
          recalculate()
        }
      }
    )

    // Observe aircraft type and model type changes
    addTask(
      Task { [weak self] in
        for await _ in Defaults.updates(
          .sf50Generation,
          .updatedThrustSchedule,
          .useRegressionModel
        ) {
          if Task.isCancelled { break }
          guard let self else { return }
          recalculate()
        }
      }
    )
  }

  private func addTask(_ task: Task<Void, Never>) {
    cancellables.insert(task)
  }

  // MARK: Calculation

  private func recalculate() {
    // Calculate weight
    let weight = Defaults[.emptyWeight] + Defaults[.payload] + fuel * Defaults[.fuelDensity]

    // Create configuration
    let configuration = Configuration(
      weight: weight,
      flapSetting: .flapsUp,
      iceProtection: iceProtection
    )

    // Create conditions
    let conditions = Conditions(
      windDirection: nil,
      windSpeed: nil,
      temperature: OAT,
      seaLevelPressure: nil
    )

    // Create a dummy runway input for climb calculations
    // (not used for enroute climb, but required by model initializer)
    let dummyRunway = RunwayInput(
      id: "CLIMB",
      elevation: altitude,
      trueHeading: Measurement(value: 0, unit: UnitAngle.degrees),
      gradient: 0.0,
      length: Measurement(value: 10_000, unit: UnitLength.feet),
      takeoffRun: nil,
      takeoffDistance: Measurement(value: 10_000, unit: UnitLength.feet),
      landingDistance: nil,
      notam: nil,
      airportVariation: Measurement(value: 0, unit: UnitAngle.degrees)
    )

    let m: any PerformanceModel
    do {
      m = try PerformanceCalculator(settings: Defaults.Keys.performanceSettings).model(
        conditions: conditions,
        configuration: configuration,
        runway: dummyRunway
      )
    } catch {
      SentrySDK.capture(error: error)
      climbSpeed = .invalid
      climbRate = .invalid
      climbGradient = .invalid
      substitutedWeight = nil
      return
    }
    climbSpeed = m.enrouteClimbSpeedKIAS.map { value, uncertainty in
      (
        Measurement(value: value, unit: UnitSpeed.knots),
        uncertainty.map { Measurement(value: $0, unit: UnitSpeed.knots) }
      )
    }
    climbRate = m.enrouteClimbRateFtMin.map { value, uncertainty in
      (
        Measurement(value: value, unit: UnitSpeed.feetPerMinute),
        uncertainty.map { Measurement(value: $0, unit: UnitSpeed.feetPerMinute) }
      )
    }
    climbGradient = m.enrouteClimbGradientFtNM.map { value, uncertainty in
      (
        Measurement(value: value, unit: UnitSlope.feetPerNauticalMile),
        uncertainty.map { Measurement(value: $0, unit: UnitSlope.feetPerNauticalMile) }
      )
    }
    substitutedWeight = substitutedWeight(in: m)
  }

  private func substitutedWeight(in model: any PerformanceModel) -> Measurement<UnitMass>? {
    guard case .offscaleLow(.some) = model.enrouteClimbGradientFtNM,
      case .belowLightest(let chartedLb) = model.enrouteClimbUncoveredWeight
    else { return nil }
    return .init(value: chartedLb, unit: .pounds)
  }

  // MARK: Deinitialization

  isolated deinit {
    for task in cancellables { task.cancel() }
  }
}
