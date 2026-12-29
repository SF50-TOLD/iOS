import Foundation
import MeasurementKit
import SF50_Shared

// MARK: - Base Report Data

/// Base class for generating TLR performance data using the Template Method pattern.
///
/// ``BaseReportData`` provides the algorithm skeleton for calculating performance
/// across all runways and scenarios. Subclasses override template methods to provide
/// takeoff-specific or landing-specific calculations.
///
/// ## Template Methods
///
/// Subclasses must override:
/// - ``calculatePerformance(for:conditions:config:)``: Calculates performance for one runway
/// - ``determineMaxWeight(runway:)``: Finds maximum weight for a runway
/// - ``createScenario(name:runways:)``: Creates a typed scenario from results
///
/// ## Usage
///
/// ```swift
/// let reportData = TakeoffReportData(input: input, scenarios: scenarios)
/// let output = reportData.generate()
/// ```
///
/// ## See Also
///
/// - ``TakeoffReportData``
/// - ``LandingReportData``
class BaseReportData<PerformanceType, ScenarioType> {
  /// Input configuration for the report.
  let input: PerformanceInput

  /// Calculator carrying the report's model choice, aircraft, safety factors and VREF additive.
  var calculator: PerformanceCalculator {
    .init(
      input.aircraft,
      policies: input.policies,
      useRegressionModel: input.useRegressionModel
    )
  }

  /// Scenarios to calculate performance for.
  let scenarios: [PerformanceScenario]

  /**
   * Creates a new report data generator.
   *
   * - Parameters:
   *   - input: Performance calculation inputs.
   *   - scenarios: What-if scenarios to calculate.
   */
  init(
    input: PerformanceInput,
    scenarios: [PerformanceScenario]
  ) {
    self.input = input
    self.scenarios = scenarios
  }

  // MARK: - Template Methods (to be overridden)

  // swiftlint:disable unavailable_function

  /// Calculates performance for a single runway. Override in subclass.
  func calculatePerformance(
    for _: RunwayInput,
    conditions _: Conditions,
    config _: Configuration
  ) -> PerformanceType {
    fatalError("Subclasses must override calculatePerformance(for:conditions:config:)")
  }

  /// Searches for the maximum weight and what limits it for a runway. Override in subclass.
  func determineMaxWeight(runway _: RunwayInput) -> LimitSearchResult<UnitMass> {
    fatalError("Subclasses must override determineMaxWeight(runway:)")
  }

  /// Creates a typed scenario from runway results. Override in subclass.
  func createScenario(name _: String, runways _: [RunwayInput: PerformanceType]) -> ScenarioType {
    fatalError("Subclasses must override createScenario(name:runways:)")
  }

  /// Whether a runway's lengths in a configuration are for conditions the AFM doesn't cover.
  /// Override in subclass.
  func lengthsAreOffscale(runway _: RunwayInput, config _: Configuration) -> Bool {
    fatalError("Subclasses must override lengthsAreOffscale(runway:config:)")
  }

  // swiftlint:enable unavailable_function

  // MARK: - Common Implementation

  /// Generates complete report output with runway info and all scenarios.
  func generate() -> ReportOutput<ScenarioType> {
    let runways = generateRunwayInfo()
    let scenarios = generateScenarios()

    return .init(runwayInfo: runways, scenarios: scenarios)
  }

  /// Generates max weight analysis for all runways.
  func generateRunwayInfo() -> [RunwayInput: RunwayInfo] {
    input.airport.runways.sorted().reduce(into: [:]) { dict, runway in
      let result = determineMaxWeight(runway: runway)

      dict[runway] = .init(
        maxWeight: result.limit,
        limitingFactor: .init(result.bindingConstraint),
        limitIsOffscale: isOffscale(result, runway: runway),
        contamination: runway.notam?.contamination
      )
    }
  }

  /// Whether a maximum weight rests on lengths for conditions the AFM doesn't cover.
  private func isOffscale(_ result: LimitSearchResult<UnitMass>, runway: RunwayInput) -> Bool {
    guard result.reliesOnOffscaleData, let limit = result.limit else { return false }
    return lengthsAreOffscale(
      runway: runway,
      config: .init(weight: limit, flapSetting: input.configuration.flapSetting)
    )
  }

  /// Generates performance calculations for all scenarios.
  func generateScenarios() -> [ScenarioType] {
    scenarios.map { scenarioDef in
      let runways = calculatePerformanceForAllRunways(scenario: scenarioDef)
      return createScenario(name: scenarioDef.name, runways: runways)
    }
  }

  /// Calculates performance for all runways under a given scenario.
  func calculatePerformanceForAllRunways(
    scenario: PerformanceScenario
  ) -> [RunwayInput: PerformanceType] {
    input.airport.runways.reduce(into: [:]) { runways, runway in
      // Apply scenario adjustments for this specific runway
      let (conditions, config, adjustedRunway) = scenario.apply(
        baseConditions: input.conditions,
        baseConfiguration: input.configuration,
        runway: runway
      )

      let performance = calculatePerformance(
        for: adjustedRunway,
        conditions: conditions,
        config: config
      )
      runways[runway] = performance
    }
  }
}
