public import Foundation
import MeasurementKit

// MARK: - Path integration

extension ClimbProfile {
  /// The climb gradient at an altitude, or `nil` where the performance data gives none that climbs.
  ///
  /// The regression equations can put a heavy airplane on a hot day at no gradient or a descent.
  public func gradientFtPerNM(at altitudeFt: Double, schedule: ClimbSchedule) -> Double? {
    let gradient = gradient(at: .init(value: altitudeFt, unit: .feet), schedule: schedule).nominal?
      .converted(to: .feetPerNauticalMile).value
    return gradient.flatMap { $0 > 0 ? $0 : nil }
  }

  /// The true airspeed climbed at, or `nil` where the performance data gives none.
  func trueAirspeedKts(at altitudeFt: Double, schedule: ClimbSchedule) -> Double? {
    trueAirspeed(at: .init(value: altitudeFt, unit: .feet), schedule: schedule).nominal?
      .converted(to: .knots).value
  }

  /// Whether an altitude is above those a schedule's AFM charts cover.
  ///
  /// Between two levels, the higher one decides: a gradient interpolated to it is no better than its
  /// own.
  func isAboveCharts(atFt altitudeFt: Double, schedule: ClimbSchedule) -> Bool {
    levelsAround(altitudeFt).last?.climbData(for: schedule)?.isAboveCharts ?? false
  }

  /// Whether an equation gives the gradient at an altitude for conditions the AFM's charts don't
  /// cover.
  func isExtrapolated(atFt altitudeFt: Double, schedule: ClimbSchedule) -> Bool {
    levelsAround(altitudeFt).contains { $0.climbData(for: schedule)?.isExtrapolated == true }
  }

  /// The levels the figures at an altitude come from, lowest first.
  private func levelsAround(_ altitudeFt: Double) -> [Level] {
    let altitude = Measurement(value: altitudeFt, unit: UnitLength.feet)
    guard let above = levels.firstIndex(where: { $0.altitude >= altitude }) else {
      return levels.suffix(1)
    }
    let isAtLevel = above == 0 || levels[above].altitude == altitude
    return isAtLevel ? [levels[above]] : [levels[above - 1], levels[above]]
  }

  /// The wind at an altitude, with a wind that isn't known taken as calm.
  func wind(at altitudeFt: Double) -> (directionDeg: Double, speedKts: Double) {
    let altitude = Measurement(value: altitudeFt, unit: UnitLength.feet)
    return (
      windDirection(at: altitude)?.converted(to: .degrees).value ?? 0,
      windSpeed(at: altitude)?.converted(to: .knots).value ?? 0
    )
  }
}

// MARK: - Climbs the charts don't cover

extension ClimbProfile {
  /// The step of the search for an altitude the airplane can't climb through.
  private static let searchStepFt = 50.0

  /// The lowest altitude between two whose gradient is no climb, or `nil` where every gradient
  /// between them is one.
  public func lowestAltitudeWithoutClimb(
    from bottom: Measurement<UnitLength>,
    to top: Measurement<UnitLength>,
    schedule: ClimbSchedule
  ) -> Measurement<UnitLength>? {
    let altitudesFt = stride(
      from: bottom.converted(to: .feet).value,
      through: top.converted(to: .feet).value,
      by: Self.searchStepFt
    )
    return altitudesFt.first { gradientFtPerNM(at: $0, schedule: schedule) == nil }
      .map { .init(value: $0, unit: .feet) }
  }
}

// MARK: - Weights outside the charts

extension ClimbProfile {
  /// The lightest charted weight, where its figures stand in for a lighter airplane's, or `nil`
  /// where the figures are for the airplane's own weight.
  public func substitutedWeight(for schedule: ClimbSchedule) -> Measurement<UnitMass>? {
    levels.lazy.compactMap { $0.climbData(for: schedule)?.substitutedWeight }.first
  }

  /// The heaviest charted weight, where the airplane is too heavy for the charts to have figures,
  /// or `nil` where its weight isn't above them.
  public func exceededWeight(for schedule: ClimbSchedule) -> Measurement<UnitMass>? {
    levels.lazy.compactMap { $0.climbData(for: schedule)?.exceededWeight }.first
  }
}

extension ClimbProfile.ClimbData {
  /// Whether an equation gives the gradient for conditions the AFM's charts don't cover.
  fileprivate var isExtrapolated: Bool { gradient.figures.contains(where: \.isExtrapolated) }

  /// Whether an equation gives the gradient for an altitude above those the AFM's charts cover.
  fileprivate var isAboveCharts: Bool {
    gradient.figures.contains { figure in
      figure.equations.values.contains { $0.extrapolated[Variable.altitude.rawValue] == .above }
    }
  }

  /// The lightest charted weight, where the gradient is that weight's rather than the airplane's.
  var substitutedWeight: Measurement<UnitMass>? {
    gradient.held.first { $0.variable == .weight && $0.side == .below }
      .map { .init(value: $0.heldAt, unit: .pounds) }
  }

  /// The heaviest charted weight, where the airplane is heavier and so has no gradient.
  fileprivate var exceededWeight: Measurement<UnitMass>? {
    guard let input = gradient.figure?.refusal?.outsideInput,
      input.variable == Variable.weight.rawValue, input.side == .above
    else { return nil }
    return .init(value: input.nearest, unit: .pounds)
  }
}

extension Figure {
  /// Whether an equation was read for conditions the AFM's charts don't cover.
  ///
  /// Below sea level the AFM has its sea-level figures used, which are what an equation gives there.
  fileprivate var isExtrapolated: Bool {
    equations.values.contains { reading in
      reading.atBlankCell
        || reading.extrapolated.contains { variable, side in
          variable != Variable.altitude.rawValue || side == .above
        }
    }
  }
}
