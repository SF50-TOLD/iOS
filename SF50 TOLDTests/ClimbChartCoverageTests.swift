import CoreLocation
import Defaults
import Foundation
import SF50_Shared
import Testing

@testable import SF50_TOLD

/// What a profile says about conditions the climb charts don't cover.
@Suite
struct `Climb chart coverage` {

  /// The go-around's schedule: the takeoff climb for two minutes, then the obstacle climb.
  private static let plan = ProcedurePathGenerator.ClimbPlan(segments: [
    .init(schedule: .takeoff, upperBound: .time(.init(value: 2, unit: .minutes))),
    .init(schedule: .enrouteObstacle(antiIce: false))
  ])

  private func climbProfile(
    weightLb: Double,
    temperatureC: Double = 15,
    altitudesFt: [Double] = [0, 3000],
    useRegressionModel: Bool
  ) -> ClimbProfile {
    PerformanceCalculator(.g2Plus, useRegressionModel: useRegressionModel).climbProfile(
      weight: .init(value: weightLb, unit: .pounds),
      through: altitudesFt.map {
        .init(
          altitude: .init(value: $0, unit: .feet),
          conditions: .init(temperature: .init(value: temperatureC, unit: .celsius))
        )
      }
    )
  }

  /// The Climb tab's figures at sea level for an airplane of a given weight.
  ///
  /// Stays synchronous on the main actor, so that nothing in the app hosting these tests sees the
  /// settings while they are changed.
  @MainActor
  private func climbTab(
    weightLb: Double,
    useRegressionModel: Bool
  ) throws -> ClimbPerformanceViewModel {
    let emptyWeight = Defaults[.emptyWeight], payload = Defaults[.payload],
      fuel = Defaults[.takeoffFuel], modelSetting = Defaults[.useRegressionModel]
    defer {
      Defaults[.emptyWeight] = emptyWeight
      Defaults[.payload] = payload
      Defaults[.takeoffFuel] = fuel
      Defaults[.useRegressionModel] = modelSetting
    }

    Defaults[.emptyWeight] = .init(value: weightLb, unit: .pounds)
    Defaults[.payload] = .init(value: 0, unit: .pounds)
    Defaults[.takeoffFuel] = .init(value: 0, unit: .gallons)
    Defaults[.useRegressionModel] = useRegressionModel
    return .init(container: try AppStore.makeInMemoryContainer())
  }

  private func generator(flying climbProfile: ClimbProfile) -> ProcedurePathGenerator {
    .init(
      climbProfile: climbProfile,
      plan: Self.plan,
      magneticVariation: .init(value: 13, unit: .degrees)
    )
  }

  private func path(
    from generator: ProcedurePathGenerator,
    startAltitudeFt: Double = 9
  ) throws -> ProcedurePath {
    try #require(
      generator.headingPath(
        from: .init(latitude: 37.72, longitude: -122.22),
        magneticDirection: .init(value: 280, unit: .degrees),
        isHeading: true,
        startAltitudeFt: startAltitudeFt,
        targetAltitudeFt: startAltitudeFt + 2000
      )
    )
  }

  private func failure(of climbProfile: ClimbProfile) -> PathFailure {
    .init(
      climbProfile: climbProfile,
      plan: Self.plan,
      from: .init(value: 9, unit: .feet),
      to: .init(value: 2009, unit: .feet)
    )
  }

  @Test(arguments: [true, false])
  func `plots the climb of an aircraft lighter than the charts cover`(useRegressionModel: Bool)
    throws
  {
    let climbProfile = climbProfile(weightLb: 4200, useRegressionModel: useRegressionModel),
      path = try path(from: generator(flying: climbProfile))
    #expect(path.points.last?.altitudeFt == 2009)
  }

  @Test
  func `names the heaviest charted weight to a heavier aircraft by the tables`() throws {
    let profile = climbProfile(weightLb: 6100, useRegressionModel: false)
    #expect(
      failure(of: profile) == .tooHeavy(heaviestCharted: .init(value: 6000, unit: .pounds))
    )
  }

  @Test
  func `reports a temperature off the tables as outside them, not as a gap in them`() throws {
    let profile = climbProfile(weightLb: 4200, temperatureC: 55, useRegressionModel: false)
    #expect(failure(of: profile) == .outsideCharts(altitude: .init(value: 9, unit: .feet)))
  }

  @Test
  func `marks a climb as extrapolated only where the equations go beyond the charts`() throws {
    func isExtrapolated(
      weightLb: Double,
      temperatureC: Double = 15,
      altitudesFt: [Double] = [0, 3000]
    ) throws -> Bool {
      let generator = generator(
        flying: climbProfile(
          weightLb: weightLb,
          temperatureC: temperatureC,
          altitudesFt: altitudesFt,
          useRegressionModel: true
        )
      )
      return generator.isExtrapolated(try path(from: generator))
    }

    #expect(try !isExtrapolated(weightLb: 5000))
    #expect(try !isExtrapolated(weightLb: 5000, altitudesFt: [-200, 3000]))
    #expect(try isExtrapolated(weightLb: 6100))
    #expect(try isExtrapolated(weightLb: 5000, temperatureC: 55))
  }

  /// The takeoff climb equation gives gradients above the takeoff climb chart, far better than the
  /// obstacle climb's.
  @Test
  func `climbs on the obstacle charts above the takeoff charts`() throws {
    let
      climbProfile = climbProfile(
        weightLb: 5000,
        temperatureC: -10,
        altitudesFt: [10_500, 13_500],
        useRegressionModel: true
      ),
      generator = generator(flying: climbProfile),
      points = try path(from: generator, startAltitudeFt: 10_500).points,
      gradientFtPerNM =
        (points[1].altitudeFt - points[0].altitudeFt)
        / (points[1].distanceNM - points[0].distanceNM),
      obstacleFtPerNM = try #require(
        climbProfile.gradientFtPerNM(at: 10_500, schedule: .enrouteObstacle(antiIce: false))
      )

    #expect(abs(gradientFtPerNM - obstacleFtPerNM) < 5)
  }

  @Test
  func `notes the charted weight only where its figures stand in for a lighter one`() throws {
    let schedule = ClimbSchedule.enrouteObstacle(antiIce: false)

    let tabular = climbProfile(weightLb: 4200, useRegressionModel: false)
    #expect(tabular.substitutedWeight(for: schedule) == .init(value: 4500, unit: .pounds))

    let extrapolated = climbProfile(weightLb: 4200, useRegressionModel: true)
    #expect(extrapolated.substitutedWeight(for: schedule) == nil)

    let charted = climbProfile(weightLb: 5000, useRegressionModel: false)
    #expect(charted.substitutedWeight(for: schedule) == nil)
  }

  @MainActor
  @Test
  func `notes the charted weight on the Climb tab only where its figures stand in`() throws {
    let tabular = try climbTab(weightLb: 4200, useRegressionModel: false),
      charted = try climbTab(weightLb: 4500, useRegressionModel: false)
    #expect(tabular.substitutedWeight == .init(value: 4500, unit: .pounds))
    #expect(charted.substitutedWeight == nil)
    #expect(tabular.climbGradient.nominalOrClamped == charted.climbGradient.nominalOrClamped)

    let extrapolated = try climbTab(weightLb: 4200, useRegressionModel: true)
    #expect(extrapolated.substitutedWeight == nil)
    #expect(extrapolated.climbGradient.nominal != nil)

    let tooHeavy = try climbTab(weightLb: 6100, useRegressionModel: false)
    #expect(tooHeavy.substitutedWeight == nil)
  }
}
