public import Defaults
public import Foundation
public import MeasurementKit
public import Observation
public import SwiftData

/// View model for takeoff performance calculations.
///
/// ``TakeoffPerformanceViewModel`` provides reactive takeoff performance values
/// that update automatically when inputs change. It observes user settings for
/// airport, runway, weight, and conditions, then calculates:
///
/// - ``takeoffRun`` - Ground run distance
/// - ``takeoffDistance`` - Total distance over 50ft obstacle
/// - ``takeoffClimbGradient`` - Initial climb gradient
/// - ``takeoffClimbRate`` - Initial climb rate
///
/// ## Required Climb Gradient
///
/// When a NOTAM specifies an obstacle off the departure end, ``climbRequirement`` gives what
/// clearing it takes: the gradient from the end of the takeoff distance, where the aircraft crosses
/// the 50 ft screen, to the obstacle's height.
///
/// ## NOTAM Display
///
/// Both configured NOTAMs (user-entered runway restrictions) and downloaded
/// NOTAMs (from FAA API) are tracked via ``configuredNOTAMCount`` and
/// ``downloadedNOTAMCount``.
@Observable
@MainActor
public final class TakeoffPerformanceViewModel: BasePerformanceViewModel {
  // MARK: Outputs

  public private(set) var takeoffRun: Value<Measurement<UnitLength>>
  public private(set) var takeoffDistance: Value<Measurement<UnitLength>>
  public private(set) var takeoffClimbGradient: Value<Measurement<UnitSlope>>
  public private(set) var takeoffClimbRate: Value<Measurement<UnitSpeed>>
  public private(set) var takeoffReport: TakeoffReport?

  // MARK: Computed Properties

  /// What to say beside the figures.
  public var notes: [ReportNote] { takeoffReport?.shownNotes ?? [] }

  public var NOTAMCount: Int {
    guard let notam, !notam.isEmpty else { return 0 }
    var count = 0
    if notam.contamination != nil { count += 1 }
    if notam.takeoffDistanceShortening.value > 0 { count += 1 }
    if notam.obstacleHeight.value > 0 || notam.obstacleDistance.value > 0 { count += 1 }
    return count
  }

  /// Number of configured (user-entered) NOTAMs affecting this runway
  public var configuredNOTAMCount: Int { NOTAMCount }

  /// Number of downloaded NOTAMs from the API
  public var downloadedNOTAMCount: Int { downloadedNOTAMs.count }

  /// What clearing the NOTAMed obstacle requires of the takeoff climb, or `nil` where there is no
  /// obstacle or no takeoff distance to measure from.
  public var climbRequirement: ClimbRequirement? {
    guard let takeoffDistance = takeoffDistance.nominalOrClamped,
      let availableTakeoffRun,
      let obstacle = notam.flatMap({ NOTAMInput(from: $0).obstacle })
    else { return nil }

    return obstacle.climbRequirement(
      takeoffDistance: takeoffDistance,
      availableTakeoffRun: availableTakeoffRun
    )
  }

  /// The climb gradient needed to clear the NOTAMed obstacle, or `nil` where clearing it needs no
  /// particular gradient or no gradient can.
  public var requiredClimbGradient: Measurement<UnitSlope>? {
    guard case .gradient(let required) = climbRequirement else { return nil }
    return required
  }

  public var availableTakeoffRun: Measurement<UnitLength>? {
    runway?.availableTakeoffRun(notamedBy: notam)
  }

  /// What the total distance has to fit.
  ///
  /// Where there is no ground run to compare with the takeoff run available, the total distance has
  /// to fit that as well, because the ground run is never longer.
  public var availableTakeoffDistance: Measurement<UnitLength>? {
    guard let distance = runway?.availableTakeoffDistance(notamedBy: notam) else { return nil }
    guard takeoffRun.nominalOrClamped == nil, let availableTakeoffRun else { return distance }
    return min(distance, availableTakeoffRun)
  }

  // MARK: Overrides

  override public var airportDefaultsKey: Defaults.Key<String?> { .takeoffAirport }
  override public var runwayDefaultsKey: Defaults.Key<String?> { .takeoffRunway }
  override public var fuelDefaultsKey: Defaults.Key<Measurement<UnitVolume>> { .takeoffFuel }

  // MARK: Initializers

  public init(
    container: ModelContainer,
    notamLoader: (any NOTAMLoaderProtocol)? = nil
  ) {
    takeoffRun = .notAvailable
    takeoffDistance = .notAvailable
    takeoffClimbGradient = .notAvailable
    takeoffClimbRate = .notAvailable

    super.init(
      container: container,
      notamLoader: notamLoader,
      defaultFlapSetting: .flaps50
    )
  }

  // MARK: Calculation

  override public func recalculate() {
    let report = request(.takeoff).map(calculator.takeoff)
    takeoffReport = report
    takeoffRun = report?.results.takeoffRun.reading ?? .notAvailable
    takeoffDistance = report?.results.takeoffDistance.reading ?? .notAvailable
    takeoffClimbGradient = report?.results.takeoffClimbGradient.reading ?? .notAvailable
    takeoffClimbRate = report?.results.takeoffClimbRate.reading ?? .notAvailable
  }
}
