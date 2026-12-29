import Foundation
import MeasurementKit
import SF50_Shared

/// Generates takeoff performance data for all runways and scenarios.
///
/// ``TakeoffReportData`` extends ``BaseReportData`` with takeoff-specific calculations:
/// - Ground run and total distance to 50'
/// - Climb gradient
/// - Maximum takeoff weight considering field length, AFM limits, and obstacle clearance
///
/// ## Weight Determination
///
/// The ``determineMaxWeight(runway:)`` method uses the package's limit search to find the
/// highest weight that satisfies:
/// 1. AFM performance chart limits
/// 2. Takeoff run and distance available
/// 3. Obstacle clearance from the 50 ft screen (if a NOTAM specifies an obstacle)
class TakeoffReportData: BaseReportData<TakeoffRunwayPerformance, TakeoffPerformanceScenario> {

  // MARK: - Template Method Overrides

  override func createScenario(name: String, runways: [RunwayInput: TakeoffRunwayPerformance])
    -> TakeoffPerformanceScenario
  {
    TakeoffPerformanceScenario(scenarioName: name, runways: runways)
  }

  override func calculatePerformance(
    for runway: RunwayInput,
    conditions: Conditions,
    config: Configuration
  ) -> TakeoffRunwayPerformance {
    let report = calculator.takeoff(
      .init(.takeoff, on: runway, conditions: conditions, configuration: config)
    )

    let availableRun = runway.availableTakeoffRun,
      availableDistance = runway.availableTakeoffDistance
    let groundRun = report.results.takeoffRun.reading.map { value, uncertainty in
      (
        PerformanceDistance(distance: value, availableDistance: availableRun),
        uncertainty.map { PerformanceDistance(distance: $0, availableDistance: availableRun) }
      )
    }
    let totalDistance = report.results.takeoffDistance.reading.map { value, uncertainty in
      (
        PerformanceDistance(distance: value, availableDistance: availableDistance),
        uncertainty.map { PerformanceDistance(distance: $0, availableDistance: availableDistance) }
      )
    }
    let climbRate = report.results.takeoffClimbGradient.reading

    let isValid = hasMargin(totalDistance) && runFits(report.results, availableRun)

    return TakeoffRunwayPerformance(
      groundRun: groundRun,
      totalDistance: totalDistance,
      climbRate: climbRate,
      isValid: isValid,
      notes: report.shownNotes.filter(\.accompaniesFigures)
    )
  }

  override func determineMaxWeight(runway: RunwayInput) -> LimitSearchResult<UnitMass> {
    calculator.maxTakeoffWeight(
      .init(
        .takeoff,
        on: runway,
        conditions: input.conditions,
        configuration: input.configuration
      ),
      minimumWeight: input.emptyWeight
    )
  }

  override func lengthsAreOffscale(runway: RunwayInput, config: Configuration) -> Bool {
    let results = calculator.takeoff(
      .init(.takeoff, on: runway, conditions: input.conditions, configuration: config)
    ).results
    return results.takeoffRun.isOffscale || results.takeoffDistance.isOffscale
  }

  // MARK: - Runway Fit

  /// Whether the ground run fits the run available.
  ///
  /// The total distance stands in for a ground run the AFM doesn't give, because it is never shorter.
  private func runFits(_ results: TakeoffResults, _ availableRun: Measurement<UnitLength>) -> Bool {
    let longest =
      results.takeoffRun.reading.nominalOrClamped
      ?? results.takeoffDistance.reading.nominalOrClamped
    return longest.map { $0 <= availableRun } ?? false
  }

  /// Whether a calculated distance is known and leaves the runway it was measured against.
  private func hasMargin(_ distance: Value<PerformanceDistance>) -> Bool {
    distance.nominalOrClamped.map { $0.margin >= .zero } ?? false
  }
}
