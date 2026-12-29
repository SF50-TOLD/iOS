extension PerformanceCalculator {
  /// A calculator for an SF50 on the performance model the pilot chose.
  ///
  /// - Parameters:
  ///   - variant: The airplane.
  ///   - policies: What the pilot adds to the manual's figures.
  ///   - useRegressionModel: Whether to read the equations fitted to the AFM tables, where there are
  ///     any, rather than the tables.
  public init(
    _ variant: SF50Variant,
    policies: PerformancePolicies = .init(),
    useRegressionModel: Bool
  ) {
    self.init(
      aircraft: variant.performanceAircraft,
      policies: policies,
      reader: useRegressionModel ? .preferEquation : .lookup
    )
  }
}
