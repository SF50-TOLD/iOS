public import CoreLocation
public import Foundation
import MeasurementKit
import MeasurementKitLocation
import NavData
public import SwiftData

/// A runway at an airport with performance-critical dimensions and properties.
///
/// ``Runway`` represents a single runway direction with associated metadata including
/// length, elevation, heading, gradient, and declared distances for takeoff and landing.
/// Each physical runway surface is represented by two ``Runway`` instances (one for each
/// direction) linked via the ``reciprocal`` relationship.
@Model
public final class Runway {
  /// Runway identifier (e.g., "28L", "09", "16R")
  public var name: String

  private var _elevation: Double?  // meters
  private var _trueHeading: Double  // degrees

  /// Runway gradient as a fraction (positive = upslope, negative = downslope)
  public var gradient: Float?  // fraction

  private var _length: Double  // meters
  private var _takeoffRun: Double?  // meters
  private var _takeoffDistance: Double?  // meters
  private var _landingDistance: Double?  // meters

  private var _surfaceType: String?

  /// Whether the runway surface is turf (grass) rather than paved
  public var isTurf: Bool { surfaceType.isTurf }

  private var _thresholdLatitude: Double?  // decimal degrees
  private var _thresholdLongitude: Double?  // decimal degrees
  private var _width: Double?  // meters
  private var _thresholdCrossingHeight: Double?  // meters
  private var _glidepathAngle: Double?  // degrees
  private var _displacedThresholdDistance: Double?  // meters

  /// The airport this runway belongs to
  @Relationship(deleteRule: .nullify, inverse: \Airport.runways)
  public var airport: Airport

  /// Name of the reciprocal runway (e.g., "10R" for runway "28L")
  public var reciprocalName: String?

  /// The reciprocal runway (opposite direction on same surface)
  public var reciprocal: Runway? {
    airport.runways.first { $0.name == reciprocalName }
  }

  #Unique<Runway>([\.airport, \.name])

  /// Runway surface type as the source data recorded it, or `nil` when it recorded none or
  /// named a surface this app does not model.
  ///
  /// Backed by an optional raw value rather than stored as the enum directly:
  /// SwiftData hard-casts a stored enum when it faults a row in, so a row
  /// predating the attribute — or written by a schema version that left the
  /// column null — traps the process instead of taking a default. Reading
  /// through a raw value lets an unrecognized or missing surface stay absent.
  public var recordedSurfaceType: SurfaceType? {
    _surfaceType.flatMap(SurfaceType.init(rawValue:))
  }

  /// Runway surface type, substituting `paved` — the surface nearly every runway
  /// has — for a surface the source data never established. Read ``recordedSurfaceType`` instead
  /// where stating an unrecorded surface would mislead.
  public var surfaceType: SurfaceType {
    get { recordedSurfaceType ?? .paved }
    set { _surfaceType = newValue.rawValue }
  }

  /// Runway threshold elevation above sea level
  public var elevation: Measurement<UnitLength>? {
    get { _elevation.map { .init(value: $0, unit: .meters) } }
    set { _elevation = newValue?.converted(to: .meters).value }
  }

  /// Runway true heading in degrees
  public var trueHeading: Measurement<UnitAngle> {
    get { .init(value: _trueHeading, unit: .degrees) }
    set { _trueHeading = newValue.converted(to: .degrees).value }
  }

  /// Total runway length
  public var length: Measurement<UnitLength> {
    get { .init(value: _length, unit: .meters) }
    set { _length = newValue.converted(to: .meters).value }
  }

  /// Runway width (nil if not available)
  public var width: Measurement<UnitLength>? {
    get { _width.map { .init(value: $0, unit: .meters) } }
    set { _width = newValue?.converted(to: .meters).value }
  }

  /// Threshold crossing height for approach (nil if not available)
  public var thresholdCrossingHeight: Measurement<UnitLength>? {
    get { _thresholdCrossingHeight.map { .init(value: $0, unit: .meters) } }
    set { _thresholdCrossingHeight = newValue?.converted(to: .meters).value }
  }

  /// Glidepath angle from ILS glideslope or visual approach indicator (nil if not available)
  public var glidepathAngle: Measurement<UnitAngle>? {
    get { _glidepathAngle.map { .init(value: $0, unit: .degrees) } }
    set { _glidepathAngle = newValue?.converted(to: .degrees).value }
  }

  /// Displaced threshold distance from runway end (nil if threshold is at runway end)
  public var displacedThresholdDistance: Measurement<UnitLength>? {
    get { _displacedThresholdDistance.map { .init(value: $0, unit: .meters) } }
    set { _displacedThresholdDistance = newValue?.converted(to: .meters).value }
  }

  /// Declared takeoff run available (TORA)
  public var takeoffRun: Measurement<UnitLength>? {
    get { _takeoffRun.map { .init(value: $0, unit: .meters) } }
    set { _takeoffRun = newValue?.converted(to: .meters).value }
  }

  /// Declared takeoff distance available (TODA)
  public var takeoffDistance: Measurement<UnitLength>? {
    get { _takeoffDistance.map { .init(value: $0, unit: .meters) } }
    set { _takeoffDistance = newValue?.converted(to: .meters).value }
  }

  /// Declared landing distance available (LDA)
  public var landingDistance: Measurement<UnitLength>? {
    get { _landingDistance.map { .init(value: $0, unit: .meters) } }
    set { _landingDistance = newValue?.converted(to: .meters).value }
  }

  /// Returns runway elevation, or airport elevation if runway elevation is not available
  public var elevationOrAirportElevation: Measurement<UnitLength> { elevation ?? airport.elevation }

  /// Returns runway gradient, or estimates it from reciprocal runway elevation if available
  public var gradientOrBestGuess: Float {
    if let gradient { return gradient }
    guard let reciprocal else { return 0 }

    let myEndElevation = elevationOrAirportElevation
    let otherEndElevation = reciprocal.elevationOrAirportElevation

    return Float((otherEndElevation - myEndElevation) / length)
  }

  /// Returns declared TORA, or total length if TORA is not declared
  public var takeoffRunOrLength: Measurement<UnitLength> { takeoffRun ?? length }

  /// Returns declared TODA, or total length if TODA is not declared
  public var takeoffDistanceOrLength: Measurement<UnitLength> { takeoffDistance ?? length }

  /// Returns declared LDA, or the length beyond any displaced threshold if LDA is not declared
  public var landingDistanceOrLength: Measurement<UnitLength> {
    landingDistance ?? lengthBeyondDisplacedThreshold
  }

  /// The runway a landing can use: the pavement before a displaced threshold is not available. A
  /// displacement as long as the runway is taken to be a mistake in the data.
  private var lengthBeyondDisplacedThreshold: Measurement<UnitLength> {
    guard let displacedThresholdDistance, displacedThresholdDistance < length else { return length }
    return length - displacedThresholdDistance
  }

  /// Runway magnetic heading, calculated from true heading and airport magnetic variation
  public var magneticHeading: Measurement<UnitAngle> {
    trueHeading.toMagnetic(variation: airport.variation)
  }

  /// Threshold coordinate if available, or `nil` if coordinates are not known
  public var thresholdCoordinate: CLLocationCoordinate2D? {
    guard let _thresholdLatitude, let _thresholdLongitude else { return nil }
    return CLLocationCoordinate2D(latitude: _thresholdLatitude, longitude: _thresholdLongitude)
  }

  /// Whether threshold coordinates are available for this runway
  public var hasThresholdCoordinates: Bool { thresholdCoordinate != nil }

  /// Coordinate at the physical start of the runway for takeoff operations.
  ///
  /// Displaced thresholds only affect landing; takeoff can use the full runway
  /// from its physical start. This returns the coordinate at the start of the
  /// runway surface, calculated by moving backwards from the landing threshold
  /// by the displaced threshold distance if present.
  ///
  /// Returns `nil` if threshold coordinates are not available.
  public var takeoffStartCoordinate: CLLocationCoordinate2D? {
    guard let threshold = thresholdCoordinate else { return nil }

    // If there's no displacement, takeoff starts at the threshold
    guard let displacedThresholdDistance, displacedThresholdDistance.value > 0 else {
      return threshold
    }

    // Calculate backwards from threshold (opposite of runway heading)
    return threshold.geoCoordinate
      .offset(bearing: .init(trueHeading.reciprocal), distance: displacedThresholdDistance)
      .clCoordinate
  }

  /**
   * Creates a new runway.
   *
   * - Parameters:
   *   - name: Runway designator (e.g., "28L", "09").
   *   - elevation: Threshold elevation, or `nil` to use airport elevation.
   *   - trueHeading: Runway true heading.
   *   - gradient: Runway slope as fraction, or `nil` if unknown.
   *   - length: Total runway length.
   *   - takeoffRun: Declared TORA, or `nil` to use full length.
   *   - takeoffDistance: Declared TODA, or `nil` to use full length.
   *   - landingDistance: Declared LDA, or `nil` to use the length beyond any displaced threshold.
   *   - width: Runway width, or `nil` if not available.
   *   - surfaceType: Runway surface type (.paved, .grooved, .pfc, or .turf).
   *   - thresholdCoordinate: Threshold location, or `nil` if not available.
   *   - thresholdCrossingHeight: TCH for approach, or `nil` if not available.
   *   - glidepathAngle: Glidepath angle from ILS or PAPI/VASI, or `nil` if not available.
   *   - displacedThresholdDistance: Distance from runway end to threshold, or `nil` if not displaced.
   *   - airport: The airport this runway belongs to.
   */
  public init(
    name: String,
    elevation: Measurement<UnitLength>?,
    trueHeading: Measurement<UnitAngle>,
    gradient: Float?,
    length: Measurement<UnitLength>,
    width: Measurement<UnitLength>? = nil,
    takeoffRun: Measurement<UnitLength>?,
    takeoffDistance: Measurement<UnitLength>?,
    landingDistance: Measurement<UnitLength>?,
    surfaceType: SurfaceType,
    thresholdCoordinate: CLLocationCoordinate2D? = nil,
    thresholdCrossingHeight: Measurement<UnitLength>? = nil,
    glidepathAngle: Measurement<UnitAngle>? = nil,
    displacedThresholdDistance: Measurement<UnitLength>? = nil,
    airport: Airport
  ) {
    self.name = name
    _elevation = elevation?.converted(to: .meters).value
    _trueHeading = trueHeading.converted(to: .degrees).value
    self.gradient = gradient
    _length = length.converted(to: .meters).value
    _width = width?.converted(to: .meters).value
    _takeoffRun = takeoffRun?.converted(to: .meters).value
    _takeoffDistance = takeoffDistance?.converted(to: .meters).value
    _landingDistance = landingDistance?.converted(to: .meters).value
    _surfaceType = surfaceType.rawValue
    _thresholdLatitude = thresholdCoordinate?.latitude
    _thresholdLongitude = thresholdCoordinate?.longitude
    _thresholdCrossingHeight = thresholdCrossingHeight?.converted(to: .meters).value
    _glidepathAngle = glidepathAngle?.converted(to: .degrees).value
    _displacedThresholdDistance = displacedThresholdDistance?.converted(to: .meters).value
    self.airport = airport
    reciprocalName = nil
  }
}

// MARK: - Distances a NOTAM restricts

extension Runway {
  /// Takeoff run available, less any shortening `notam` declares.
  ///
  /// A ground run has to fit the run rather than the distance, which differ wherever a runway has
  /// a clearway.
  ///
  /// - Parameter notam: The NOTAM restricting this runway, or `nil` if none does.
  public func availableTakeoffRun(notamedBy notam: NOTAM?) -> Measurement<UnitLength> {
    takeoffRunOrLength - (notam?.takeoffDistanceShortening ?? .zero)
  }

  /// Takeoff distance available, less any shortening `notam` declares.
  ///
  /// - Parameter notam: The NOTAM restricting this runway, or `nil` if none does.
  public func availableTakeoffDistance(notamedBy notam: NOTAM?) -> Measurement<UnitLength> {
    takeoffDistanceOrLength - (notam?.takeoffDistanceShortening ?? .zero)
  }

  /// Landing distance available, less any shortening `notam` declares.
  ///
  /// - Parameter notam: The NOTAM restricting this runway, or `nil` if none does.
  public func availableLandingDistance(notamedBy notam: NOTAM?) -> Measurement<UnitLength> {
    landingDistanceOrLength - (notam?.landingDistanceShortening ?? .zero)
  }
}

extension Runway: RunwayOrientation {}
