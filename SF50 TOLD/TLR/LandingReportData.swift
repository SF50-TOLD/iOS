import Foundation
import MeasurementKit
import SF50_Shared

/// Generates landing performance data for all runways and scenarios.
///
/// ``LandingReportData`` extends ``BaseReportData`` with landing-specific calculations:
/// - Vref (reference speed)
/// - Landing ground run and total distance from 50'
/// - Go-around climb gradient compliance
/// - Maximum landing weight considering field length, AFM limits, and climb requirements
///
/// ## Weight Determination
///
/// The ``determineMaxWeight(runway:)`` method uses the package's limit search to find the
/// highest weight that satisfies:
/// 1. AFM performance chart limits
/// 2. Landing distance available
/// 3. Go-around climb gradient requirements
class LandingReportData: BaseReportData<LandingRunwayPerformance, LandingPerformanceScenario> {

  // MARK: - Template Method Overrides

  override func createScenario(name: String, runways: [RunwayInput: LandingRunwayPerformance])
    -> LandingPerformanceScenario
  {
    LandingPerformanceScenario(scenarioName: name, runways: runways)
  }

  override func calculatePerformance(
    for runway: RunwayInput,
    conditions: Conditions,
    config: Configuration
  ) -> LandingRunwayPerformance {
    let report = calculator.landing(
      .init(.landing, on: runway, conditions: conditions, configuration: config)
    )

    let available = runway.availableLandingDistance
    let landingRun = report.results.landingRun.reading.map { value, uncertainty in
      (
        PerformanceDistance(distance: value, availableDistance: available),
        uncertainty.map { PerformanceDistance(distance: $0, availableDistance: available) }
      )
    }
    let landingDistance = report.results.landingDistance.reading.map { value, uncertainty in
      (
        PerformanceDistance(distance: value, availableDistance: available),
        uncertainty.map { PerformanceDistance(distance: $0, availableDistance: available) }
      )
    }

    let goAround = report.results.meetsGoAroundClimbGradient.value

    return LandingRunwayPerformance(
      Vref: report.results.Vref.reading,
      landingRun: landingRun,
      landingDistance: landingDistance,
      meetsGoAroundRequirement: goAround,
      isValid: hasMargin(landingDistance) && !rulesOutGoAround(goAround),
      notes: report.shownNotes.filter(\.accompaniesFigures)
    )
  }

  override func determineMaxWeight(runway: RunwayInput) -> LimitSearchResult<UnitMass> {
    calculator.maxLandingWeight(
      .init(
        .landing,
        on: runway,
        conditions: input.conditions,
        configuration: input.configuration
      ),
      minimumWeight: input.emptyWeight
    )
  }

  override func lengthsAreOffscale(runway: RunwayInput, config: Configuration) -> Bool {
    let results = calculator.landing(
      .init(.landing, on: runway, conditions: input.conditions, configuration: config)
    ).results
    return results.landingRun.isOffscale || results.landingDistance.isOffscale
  }

  // MARK: - Runway Fit

  /// Whether a calculated distance is known and leaves the runway it was measured against.
  ///
  /// A clamped distance still answers the question, since it is the AFM's own figure for conditions
  /// milder than the ones asked for; only a refusal carrying no figure leaves the runway untested.
  private func hasMargin(_ distance: Value<PerformanceDistance>) -> Bool {
    distance.nominalOrClamped.map { $0.margin >= .zero } ?? false
  }

  /// Whether the airplane can't be said to meet the go-around climb gradient.
  ///
  /// The AFM publishes no go-around weights with the flaps up or with ice. That is reported as not
  /// available, and doesn't count against the runway.
  private func rulesOutGoAround(_ meetsRequirement: Value<Bool>) -> Bool {
    if case .notAvailable = meetsRequirement { return false }
    return meetsRequirement.nominalOrClamped != true
  }
}
