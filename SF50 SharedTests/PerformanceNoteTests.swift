import Foundation
import MeasurementKit
import Testing

@testable import SF50_Shared

/// What the notes beside the figures tell a pilot, and the figures that aren't shown without them.
@Suite
struct `Performance notes beside figures` {
  private static let contaminations: [Contamination?] = [
    nil, .wetRunway, .waterOrSlush(depth: .init(value: 0.3, unit: .inches)),
    .slushOrWetSnow(depth: .init(value: 0.1, unit: .inches)), .drySnow, .rwyCC(3), .rwyCC(6)
  ]

  private func runway(
    surface: SurfaceType = .paved,
    contamination: Contamination? = nil,
    gradient: Float = 0
  ) -> RunwayInput {
    RunwayInput(
      id: "30",
      elevation: .init(value: 5, unit: .feet),
      trueHeading: .init(value: 300, unit: .degrees),
      gradient: gradient,
      length: .init(value: 6000, unit: .feet),
      takeoffRun: nil,
      takeoffDistance: nil,
      landingDistance: nil,
      surfaceType: surface,
      notam: nil,
      airportVariation: .init(value: 0, unit: .degrees)
    )
    .withContamination(contamination)
  }

  private func notes(
    for operation: SF50_Shared.Operation,
    on runway: RunwayInput,
    weightLb: Double,
    flapSetting: FlapSetting = .flaps50,
    tailwindKts: Double = 0,
    useRegressionModel: Bool = false
  ) -> [PerformanceNote] {
    let calculator = PerformanceCalculator(.g2Plus, useRegressionModel: useRegressionModel),
      request = request(
        for: operation,
        on: runway,
        weightLb: weightLb,
        flapSetting: flapSetting,
        tailwindKts: tailwindKts
      )
    return switch operation {
      case .takeoff: calculator.takeoff(request).notes
      case .landing: calculator.landing(request).notes
    }
  }

  private func request(
    for operation: SF50_Shared.Operation,
    on runway: RunwayInput,
    weightLb: Double,
    flapSetting: FlapSetting = .flaps50,
    tailwindKts: Double = 0
  ) -> RunwayRequest {
    RunwayRequest(
      operation,
      on: runway,
      conditions: .init(
        windDirection: .init(value: 120, unit: .degrees),
        windSpeed: .init(value: tailwindKts, unit: .knots),
        temperature: .init(value: 20, unit: .celsius),
        seaLevelPressure: .init(value: 29.92, unit: .inchesOfMercury)
      ),
      configuration: .init(
        weight: .init(value: weightLb, unit: .pounds),
        flapSetting: flapSetting
      )
    )
  }

  /// A landing's figures as the widget and Siri show them.
  private func unaccompaniedLanding(
    on runway: RunwayInput,
    weightLb: Double,
    useRegressionModel: Bool
  ) -> RunwayPerformance {
    let calculator = PerformanceCalculator(.g2Plus, useRegressionModel: useRegressionModel)
    return .init(calculator.landing(request(for: .landing, on: runway, weightLb: weightLb)))
  }

  @Test(arguments: [false, true], FlapSetting.allCases)
  func `never shows a name the data files use`(
    useRegressionModel: Bool,
    flapSetting: FlapSetting
  ) {
    let dataFileName = /[a-z]\/[a-z]|=|airframe-|runway-|maximum-|minimum-/
    for surface in [SurfaceType.paved, .turf] {
      for contamination in Self.contaminations {
        let notes = notes(
          for: .landing,
          on: runway(surface: surface, contamination: contamination),
          weightLb: 6100,
          flapSetting: flapSetting,
          tailwindKts: 12,
          useRegressionModel: useRegressionModel
        )
        for note in notes where note.isShown {
          #expect(note.preferredDescription.firstMatch(of: dataFileName) == nil)
        }
      }
    }
  }

  /// The notes the app shows for a takeoff or landing.
  private func shownNotes(
    for operation: SF50_Shared.Operation,
    on runway: RunwayInput,
    useRegressionModel: Bool
  ) -> [ReportNote] {
    let calculator = PerformanceCalculator(.g2Plus, useRegressionModel: useRegressionModel),
      request = request(for: operation, on: runway, weightLb: 5500)
    return switch operation {
      case .takeoff: calculator.takeoff(request).shownNotes
      case .landing: calculator.landing(request).shownNotes
    }
  }

  @Test(arguments: [false, true], SF50_Shared.Operation.allCases)
  func `says that slope is an estimate only where it changes the total distance`(
    useRegressionModel: Bool,
    operation: SF50_Shared.Operation
  ) {
    let adverse: Float = operation == .takeoff ? 0.02 : -0.02
    func isEstimated(_ gradient: Float, _ contamination: Contamination? = nil) -> Bool {
      shownNotes(
        for: operation,
        on: runway(contamination: contamination, gradient: gradient),
        useRegressionModel: useRegressionModel
      )
      .contains(.estimatedSlope)
    }

    #expect(isEstimated(adverse))
    #expect(isEstimated(adverse, .rwyCC(3)))
    #expect(!isEstimated(0))
    #expect(isEstimated(-adverse) == useRegressionModel)
  }

  @Test(arguments: [false, true], SF50_Shared.Operation.allCases)
  func `explains a missing or estimated ground run on turf without a warning`(
    useRegressionModel: Bool,
    operation: SF50_Shared.Operation
  ) {
    let notes = shownNotes(
      for: operation,
      on: runway(surface: .turf),
      useRegressionModel: useRegressionModel
    )

    #expect(notes.contains(.noUnpavedGroundRun) == !useRegressionModel)
    #expect(notes.contains(.estimatedUnpavedGroundRun) == useRegressionModel)
    #expect(notes.allSatisfy { !$0.isCaution })
  }

  @Test
  func `counts no note on an ordinary takeoff`() {
    let notes = shownNotes(for: .takeoff, on: runway(), useRegressionModel: false)

    #expect(!notes.isEmpty)
    #expect(notes.allSatisfy { !$0.isCounted })
  }

  @Test
  func `doesn't warn a light airplane of figures held on the safe side`() {
    let notes = notes(for: .takeoff, on: runway(), weightLb: 4400)
      .filter(\.isShown)

    #expect(notes.contains { $0.code == "input_held" })
    #expect(notes.contains { $0.code == "value_is_bound" && !$0.isCaution })
  }

  @Test
  func `warns that a contaminated landing may take longer than the least the AFM gives`() {
    let runway = runway(contamination: .waterOrSlush(depth: .init(value: 0.3, unit: .inches)))
    let notes = notes(for: .landing, on: runway, weightLb: 5000)

    #expect(notes.contains { $0.code == "value_is_bound" && $0.qualifiesFigures })
  }

  @Test
  func `keeps the warning of a dry figure with a wet takeoff`() {
    let notes = notes(for: .takeoff, on: runway(contamination: .wetRunway), weightLb: 5500)

    #expect(notes.contains { $0.code == "runway_condition_not_applied" && $0.qualifiesFigures })
  }

  @Test(arguments: [false, true], [4200.0, 5000])
  func `leaves out the least a contaminated landing takes where its warning can't show`(
    useRegressionModel: Bool,
    weightLb: Double
  ) {
    let depth = Measurement(value: 0.3, unit: UnitLength.inches),
      contaminated = unaccompaniedLanding(
        on: runway(contamination: .waterOrSlush(depth: depth)),
        weightLb: weightLb,
        useRegressionModel: useRegressionModel
      )

    #expect(contaminated.groundRun == .notAvailable)
    #expect(contaminated.distance == .notAvailable)
    #expect(contaminated.VREF?.nominal != nil)
  }

  @Test
  func `keeps the extrapolated figures of a light landing where their warning can't show`() {
    let light = unaccompaniedLanding(on: runway(), weightLb: 4200, useRegressionModel: true)

    #expect(light.groundRun.nominal != nil)
    #expect(light.distance.nominal != nil)
  }
}
