public import Foundation

extension ClimbLevel {
  /// The altitude of the highest level of a standard column, and the spacing between its levels.
  private static let standardColumnTopFt = 18_000.0,
    standardColumnStepFt = 3000.0

  private static let calmDirection = Measurement(value: 0, unit: UnitAngle.degrees)

  /// The atmosphere to climb through, from a winds aloft forecast when one covers the flight.
  ///
  /// Without a forecast the column is calm: surface wind describes the first few hundred feet and
  /// nothing above. A temperature the pilot entered is carried up as a constant deviation from the
  /// standard atmosphere, which is the assumption pilots plan on. A downloaded surface report is an
  /// observation of the surface and stays there.
  ///
  /// - Parameters:
  ///   - forecast: The winds aloft forecast covering the flight, if one does.
  ///   - conditions: The measured, forecast, or entered conditions at the field.
  ///   - fieldElevation: The elevation of the departure or arrival airport.
  /// - Returns: A level at each forecast altitude, or a calm level every 3,000 ft from the field to
  ///   18,000 ft.
  public static func column(
    for forecast: WindsAloftForecast?,
    conditions: Conditions,
    fieldElevation: Measurement<UnitLength>
  ) -> [Self] {
    let altimeterSetting = conditions.hasAltimeterSetting ? conditions.seaLevelPressure : nil
    guard let forecast else {
      return standardColumn(
        conditions: conditions,
        fieldElevation: fieldElevation,
        altimeterSetting: altimeterSetting
      )
    }
    return forecast.data.entries.map { entry in
      .init(
        altitude: entry.altitude,
        conditions: .init(
          windDirection: entry.windDirection ?? calmDirection,
          windSpeed: entry.windSpeed,
          temperature: entry.temperature ?? ISATemperature(at: entry.altitude),
          seaLevelPressure: altimeterSetting
        )
      )
    }
  }

  private static func standardColumn(
    conditions: Conditions,
    fieldElevation: Measurement<UnitLength>,
    altimeterSetting: Measurement<UnitPressure>?
  ) -> [Self] {
    let fieldElevationFt = fieldElevation.converted(to: .feet).value,
      surfaceTemperatureC = conditions.temperature(at: fieldElevation).converted(to: .celsius)
        .value,
      isEntered = conditions.source == .entered && conditions.temperature != nil,
      deviationC =
        isEntered ? surfaceTemperatureC - isaTemperature(altitudeFt: fieldElevationFt) : 0

    return stride(from: fieldElevationFt, through: standardColumnTopFt, by: standardColumnStepFt)
      .map { altitudeFt in
        let temperatureC =
          altitudeFt == fieldElevationFt
          ? surfaceTemperatureC : isaTemperature(altitudeFt: altitudeFt) + deviationC
        return .init(
          altitude: .init(value: altitudeFt, unit: .feet),
          conditions: .init(
            windDirection: calmDirection,
            windSpeed: .init(value: 0, unit: .knots),
            temperature: .init(value: temperatureC, unit: .celsius),
            seaLevelPressure: altimeterSetting
          )
        )
      }
  }
}
