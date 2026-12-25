import CoreLocation
import Foundation
import SF50_Shared
import Testing

@testable import SF50_TOLD

/// What a profile says about conditions the climb charts don't cover.
@Suite
struct `Climb chart coverage` {

  /// The go-around's schedule: the takeoff climb for two minutes, then the obstacle climb.
  private static let schedule = ProcedurePathGenerator.ClimbSchedule(segments: [
    .init(profile: .takeoff, upperBound: .time(.init(value: 2, unit: .minutes))),
    .init(profile: .enrouteObstacle(antiIce: false))
  ])

  private func climbProfile(
    weightLb: Double,
    temperatureC: Double = 15,
    useRegressionModel: Bool
  ) throws -> ClimbProfile {
    try ClimbProfileGenerator.generate(
      windsAloft: [0, 3000].map {
        .init(altitudeFt: $0, temperatureC: temperatureC, windDirectionDeg: 0, windSpeedKts: 0)
      },
      weightLb: weightLb,
      aircraft: .sf50(.g2Plus),
      seaLevelPressureInHg: 29.92,
      useRegressionModel: useRegressionModel
    )
  }

  private func failure(of climbProfile: ClimbProfile) -> PathFailure {
    .init(
      climbProfile: climbProfile,
      schedule: Self.schedule,
      fromAltitudeFt: 9,
      toAltitudeFt: 2009
    )
  }

  @Test(arguments: [true, false])
  func `plots the climb of an aircraft lighter than the charts cover`(useRegressionModel: Bool)
    throws
  {
    let generator = ProcedurePathGenerator(
      climbProfile: try climbProfile(weightLb: 4200, useRegressionModel: useRegressionModel),
      schedule: Self.schedule,
      magneticVariation: .init(value: 13, unit: .degrees)
    )
    let path = try #require(
      generator.headingPath(
        from: .init(latitude: 37.72, longitude: -122.22),
        magneticDirection: .init(value: 280, unit: .degrees),
        isHeading: true,
        startAltitudeFt: 9,
        targetAltitudeFt: 2009
      )
    )
    #expect(path.points.last?.altitudeFt == 2009)
  }

  @Test(arguments: [true, false])
  func `names the heaviest charted weight to a heavier aircraft`(useRegressionModel: Bool) throws {
    let profile = try climbProfile(weightLb: 6100, useRegressionModel: useRegressionModel)
    #expect(
      failure(of: profile) == .tooHeavy(heaviestCharted: .init(value: 6000, unit: .pounds))
    )
  }

  @Test(arguments: [true, false])
  func `reports a temperature off the charts as outside them, not as a gap in them`(
    useRegressionModel: Bool
  ) throws {
    let profile = try climbProfile(
      weightLb: 4200,
      temperatureC: 55,
      useRegressionModel: useRegressionModel
    )
    #expect(failure(of: profile) == .outsideCharts(altitude: .init(value: 9, unit: .feet)))
  }

  @Test
  func `notes the charted weight only where its figures stand in for a lighter one`() throws {
    let profileType = ClimbProfile.ProfileType.enrouteObstacle(antiIce: false)

    let tabular = try climbProfile(weightLb: 4200, useRegressionModel: false)
    #expect(tabular.substitutedWeight(for: profileType) == .init(value: 4500, unit: .pounds))

    let extrapolated = try climbProfile(weightLb: 4200, useRegressionModel: true)
    #expect(extrapolated.substitutedWeight(for: profileType) == nil)

    let charted = try climbProfile(weightLb: 5000, useRegressionModel: false)
    #expect(charted.substitutedWeight(for: profileType) == nil)
  }
}
