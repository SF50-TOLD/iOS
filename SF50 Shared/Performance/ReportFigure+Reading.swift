public import Foundation

extension ReportFigure {
  /// The figure as a readout shows it.
  ///
  /// A figure read at the edge of an AFM table is marked as offscale, because the AFM never covered
  /// the conditions asked for. One computed by an equation keeps its value and uncertainty.
  ///
  /// Below sea level the AFM has its sea-level figures used, so those are its answer there rather
  /// than an offscale one.
  public var reading: Value<Measurement<UnitType>> {
    let held = heldOffCharts
    guard figure?.reader != .equation, !held.isEmpty, let edge = value.nominal else { return value }
    return held.allSatisfy { $0.side == .below }
      ? .offscaleLow(clamped: edge) : .offscaleHigh(clamped: edge)
  }

  /// Whether the figure is for conditions the AFM's charts don't cover.
  public var isOffscale: Bool { isOutsideData || !heldOffCharts.isEmpty }

  private var heldOffCharts: [HeldInput] { held.filter { !$0.isAltitudeBelowSeaLevel } }

  /// The figure as a readout shows it that can't also show the report's notes.
  ///
  /// The AFM has no length for some runway conditions, gives others as the least a contaminated
  /// runway takes, and prohibits operations outside its airport elevations. The length the package
  /// gives there all the same can't be relied on without the warning that says so.
  fileprivate func unqualifiedReading(
    _ notes: [PerformanceNote]
  ) -> Value<Measurement<UnitType>> {
    if notes.contains(where: \.isAirportElevationExceeded) { return .notAuthorized }
    return notes.contains { $0.qualifiesLength(field) } ? .notAvailable : reading
  }
}

extension HeldInput {
  /// Whether this is an altitude below sea level, read at sea level.
  fileprivate var isAltitudeBelowSeaLevel: Bool {
    variable == .altitude && side == .below && heldAt == 0
  }
}

extension PerformanceNote {
  /// Whether the note says that the airport is above or below the elevations the AFM permits.
  fileprivate var isAirportElevationExceeded: Bool {
    guard case .limitExceeded(let exceedance) = kind else { return false }
    return exceedance.variable == Variable.airportElevation.rawValue
  }

  /// Whether a length may be shorter than the runway takes, as the note says: a dry runway's where
  /// the runway isn't dry, or the least that a contaminated one takes.
  ///
  /// The least that a heavier airplane takes on a contaminated runway is approximate for a lighter
  /// one.
  fileprivate func qualifiesLength(_ field: ReportField) -> Bool {
    guard fields.contains(field) else { return false }
    return switch kind {
      case .runwayConditionNotApplied(_, let isOfSize, _): isOfSize
      case .valueIsBound(.lowerBound): Self.lengths.contains(field)
      case .dataNotApproved(let statuses, _):
        statuses.contains(.approximate) && Self.lengths.contains(field)
      default: false
    }
  }
}

extension ClimbProfile.ClimbData {
  /// The true airspeed as a readout shows it, marked as offscale where the climb speed it comes from
  /// is.
  var trueAirspeedReading: Value<Measurement<UnitSpeed>> {
    guard let edge = trueAirspeed.nominal else { return trueAirspeed }
    return switch speed.reading {
      case .offscaleLow: .offscaleLow(clamped: edge)
      case .offscaleHigh: .offscaleHigh(clamped: edge)
      default: trueAirspeed
    }
  }
}

extension RunwayPerformance {
  /// The takeoff figures a readout without room for warnings shows.
  init(_ report: TakeoffReport) {
    self.init(
      groundRun: report.results.takeoffRun.unqualifiedReading(report.notes),
      distance: report.results.takeoffDistance.unqualifiedReading(report.notes),
      climbGradient: report.results.takeoffClimbGradient.unqualifiedReading(report.notes)
    )
  }

  /// The landing figures a readout without room for warnings shows.
  init(_ report: LandingReport) {
    self.init(
      groundRun: report.results.landingRun.unqualifiedReading(report.notes),
      distance: report.results.landingDistance.unqualifiedReading(report.notes),
      VREF: report.results.Vref.reading
    )
  }
}

extension RunwaySnapshot {
  /// The length that a takeoff's or landing's total distance has to fit.
  ///
  /// Where a takeoff has no ground run to compare with the run available, the total distance has to
  /// fit that as well, because the ground run is never longer.
  public func lengthToFit(
    _ performance: RunwayPerformance?,
    for operation: Operation
  ) -> Measurement<UnitLength> {
    let distance = availableDistance(for: operation.performanceOperation)
    guard let performance, performance.groundRun.nominalOrClamped == nil else { return distance }
    return min(distance, availableRun(for: operation.performanceOperation))
  }
}
