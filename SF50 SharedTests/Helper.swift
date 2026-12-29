import Foundation
import MeasurementKit

@testable import SF50_Shared

enum Helper {

  private static let outsideCharts = climbData(
    gradient: .offscaleHigh(clamped: nil),
    speed: .offscaleHigh(clamped: nil),
    trueAirspeed: .offscaleHigh(clamped: nil)
  )

  static func createTestLeg(
    identifier: String? = "FIX",
    latitude: Double? = 37.0,
    longitude: Double? = -122.0,
    altitudeRestriction: AltitudeRestriction? = nil,
    legType: LegType = .initialFix,
    sequenceIndex: Int = 0,
    navaid: Navaid? = nil,
    dmeDistance: Measurement<UnitLength>? = nil,
    theta: Measurement<UnitAngle>? = nil
  ) -> Leg {
    Leg(
      identifier: identifier,
      latitude: latitude.map { Measurement(value: $0, unit: .degrees) },
      longitude: longitude.map { Measurement(value: $0, unit: .degrees) },
      altitudeRestriction: altitudeRestriction,
      legType: legType,
      sequenceIndex: sequenceIndex,
      navaid: navaid,
      dmeDistance: dmeDistance,
      theta: theta
    )
  }

  static func createTestNavaid(
    identifier: String = "TST",
    latitude: Double = 37.0,
    longitude: Double = -122.0,
    elevation: Double? = nil  // feet
  ) -> Navaid {
    Navaid(
      identifier: identifier,
      icaoRegion: "K2",
      type: "VOR/DME",
      latitude: .init(value: latitude, unit: .degrees),
      longitude: .init(value: longitude, unit: .degrees),
      elevation: elevation.map { .init(value: $0, unit: .feet) }
    )
  }

  /// Creates a constant-gradient climb profile for testing.
  /// Default: 300 ft/NM, 170 KIAS, ISA temps, zero wind.
  /// All five climb schedules use the same gradient and speed.
  static func createTestClimbProfile(
    gradientFtPerNM: Double = 300,
    ceilingFt: Double = .infinity,
    windDirectionDeg: Double = 0,
    windSpeedKts: Double = 0
  ) -> ClimbProfile {
    ClimbProfile(
      levels: stride(from: 0.0, through: 30000, by: 5000).map { altitudeFt in
        let climb =
          altitudeFt <= ceilingFt
          ? climbData(gradientFtPerNM: gradientFtPerNM, atFt: altitudeFt) : outsideCharts
        return .init(
          altitude: .init(value: altitudeFt, unit: .feet),
          conditions: .init(
            windDirection: .init(value: windDirectionDeg, unit: .degrees),
            windSpeed: .init(value: windSpeedKts, unit: .knots)
          ),
          data: .init(uniqueKeysWithValues: ClimbSchedule.allSF50.map { ($0, climb) })
        )
      }
    )
  }

  private static func climbData(gradientFtPerNM: Double, atFt altitudeFt: Double)
    -> ClimbProfile.ClimbData
  {
    let speedKts = 170.0,
      trueAirspeedKts = trueAirspeed(
        indicatedAirspeedKts: speedKts,
        pressurePa: pressureAtAltitude(
          seaLevelPressurePa: standardSeaLevelPressure.converted(to: .newtonsPerMetersSquared)
            .value,
          altitudeM: altitudeFt * feetToMeters
        ),
        temperatureC: isaTemperature(altitudeFt: altitudeFt)
      )
    return climbData(
      gradient: .value(.init(value: gradientFtPerNM, unit: .feetPerNauticalMile)),
      speed: .value(.init(value: speedKts, unit: .knots)),
      trueAirspeed: .value(.init(value: trueAirspeedKts, unit: .knots))
    )
  }

  private static func climbData(
    gradient: Value<Measurement<UnitSlope>>,
    speed: Value<Measurement<UnitSpeed>>,
    trueAirspeed: Value<Measurement<UnitSpeed>>
  ) -> ClimbProfile.ClimbData {
    .init(
      gradient: .init(field: .climbGradient, identity: .climbClimbGradient, value: gradient),
      rate: .init(field: .climbRate, identity: .climbClimbRate, value: .notAvailable),
      speed: .init(field: .climbSpeed, identity: .climbSpeedClimb, value: speed),
      trueAirspeed: trueAirspeed
    )
  }
}
