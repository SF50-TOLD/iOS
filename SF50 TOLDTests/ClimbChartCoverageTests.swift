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
    useRegressionModel: Bool
  ) throws -> ClimbProfile {
    try ClimbProfileGenerator.generate(
      windsAloft: [0, 3000].map {
        .init(altitudeFt: $0, temperatureC: 15, windDirectionDeg: 0, windSpeedKts: 0)
      },
      weightLb: weightLb,
      aircraft: .sf50(.g2Plus),
      seaLevelPressureInHg: 29.92,
      useRegressionModel: useRegressionModel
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
