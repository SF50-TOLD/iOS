public import Defaults
public import Foundation
public import NavData
public import SwiftData

// MARK: - Defaults

// UserDefaults is documented as thread-safe, but the SDK does not declare it Sendable. The keys
// reach this one instance through `groupDefaults`, which keeps the unsafe reference in one place.
nonisolated(unsafe) private let sharedGroupDefaults = UserDefaults(
  suiteName: "group.codes.tim.TOLD"
)!
private var groupDefaults: UserDefaults { unsafe sharedGroupDefaults }
public let latestSchemaVersion = 9

extension TerrainRegion: Defaults.Serializable {}
extension AirportDataCodable.SupplementarySource: @retroactive Defaults.Serializable {}

extension TerrainRegion {
  /// Regions the pilot has asked for, as the app and its extensions share them.
  public static var requested: Set<Self> { Defaults[.requestedTerrainRegions] }
}

extension Defaults.Keys {
  /// Which generation of the nav-data store the app is reading.
  ///
  /// An import writes the next generation to its own file and this is switched to it only once
  /// that file has been opened and found sound. Recording a number is the whole of the swap: no
  /// store is ever overwritten, so an import that dies part-way leaves a file nobody points at
  /// rather than a dataset half-replaced.
  ///
  /// Lives in the group suite because the widget and the App Intents surfaces open the same store.
  public static let activeNavDataGeneration = Key<Int>(
    "SF50/3/activeNavDataGeneration",
    default: 0,
    suite: groupDefaults
  )

  /// Terrain regions the pilot has asked for, whether or not a payload is on disk right now.
  ///
  /// Asset packs are purgeable: the system reclaims one under storage pressure without telling
  /// the app, leaving a region that looks exactly like one nobody ever downloaded. This is the
  /// record that tells those two apart, so a reclaimed region can say so rather than quietly
  /// reverting to “not downloaded”.
  public static let requestedTerrainRegions = Key<Set<TerrainRegion>>(
    "SF50/3/requestedTerrainRegions",
    default: [],
    suite: groupDefaults
  )
  public static let emptyWeight = Key<Measurement<UnitMass>>(
    "SF50/3/emptyWeight",
    default: .init(value: 3550, unit: .pounds),
    suite: groupDefaults
  )
  public static let fuelDensity = Key<Measurement<UnitDensity>>(
    "SF50/3/fuelDensity",
    default: .init(value: 6.76, unit: .poundsPerGallon),
    suite: groupDefaults
  )
  public static let safetyFactorDry = Key<Double>(
    "SF50/3/safetyFactorDry",
    default: 1.0,
    suite: groupDefaults
  )
  /// The safety factor for a runway covered in standing water, slush or snow, and for a takeoff
  /// from any runway that isn't dry.
  ///
  /// ``performancePolicies`` applies the dry factor instead where that is the larger.
  public static let safetyFactorContaminated = Key<Double>(
    "SF50/3/safetyFactorWet",
    default: 1.0,
    suite: groupDefaults
  )
  public static let VREFAdditive = Key<Measurement<UnitSpeed>>(
    "SF50/3/VREFAdditive",
    default: .init(value: 0, unit: .knots),
    suite: groupDefaults
  )
  public static let updatedThrustSchedule = Key<Bool>(
    "SF50/3/updatedThrustSchedule",
    default: false,
    suite: groupDefaults
  )
  public static let sf50Generation = Key<SF50Generation?>(
    "SF50/3/aircraftType",
    suite: groupDefaults
  )

  /// The airplane the stored settings describe.
  ///
  /// This combines `sf50Generation` and `updatedThrustSchedule` into a single value. For a G2, the
  /// thrust schedule state is embedded in the variant.
  public static var aircraft: SF50Variant {
    .init(
      generation: Defaults[.sf50Generation],
      updatedThrustSchedule: Defaults[.updatedThrustSchedule]
    )
  }

  public static let defaultScenariosSeeded = Key<Bool>(
    "SF50/3/defaultScenariosSeeded",
    default: false,
    suite: groupDefaults
  )
  public static let useRegressionModel = Key<Bool>(
    "TOLD/3/useRegressionModel",
    default: false,
    suite: groupDefaults
  )

  public static let favoriteAirports = Key<Set<String>>(
    "TOLD/3/favoriteAirports",
    default: []
  )
  public static let recentAirports = Key<[String]>(
    "TOLD/3/recentAirports",
    default: []
  )

  public static let payload = Key<Measurement<UnitMass>>(
    "SF50/3/payload",
    default: .init(value: 0, unit: .pounds),
    suite: groupDefaults
  )
  public static let takeoffFuel = Key<Measurement<UnitVolume>>(
    "SF50/3/takeoffFuel",
    default: .init(value: 0, unit: .gallons),
    suite: groupDefaults
  )
  public static let landingFuel = Key<Measurement<UnitVolume>>(
    "SF50/3/landingFuel",
    default: .init(value: 0, unit: .gallons),
    suite: groupDefaults
  )

  public static let takeoffAirport = Key<String?>(
    "SF50/3/takeoffAirport",
    suite: groupDefaults
  )
  public static let landingAirport = Key<String?>(
    "SF50/3/landingAirport",
    suite: groupDefaults
  )
  public static let takeoffRunway = Key<String?>(
    "SF50/3/takeoffRunway",
    suite: groupDefaults
  )
  public static let landingRunway = Key<String?>(
    "SF50/3/landingRunway",
    suite: groupDefaults
  )

  /// The sources beyond NASR, CIFP, DOF, and OurAirports in the installed dataset, with the
  /// attribution each requires
  public static let supplementarySources = Key<[AirportDataCodable.SupplementarySource]>(
    "TOLD/4/supplementarySources",
    default: [],
    suite: groupDefaults
  )

  public static let ourAirportsLastUpdated = Key<Date?>(
    "TOLD/4/ourAirportsLastUpdated",
    suite: groupDefaults
  )
  public static let schemaVersion = Key<Int>(
    "TOLD/3/schemaVersion",
    default: latestSchemaVersion,
    suite: groupDefaults
  )
  public static let initialSetupComplete = Key<Bool>(
    "SF50/3/initialSetupComplete",
    default: false,
    suite: groupDefaults
  )
  public static let useAirportLocalTime = Key<Bool>(
    "TOLD/3/useAirportLocalTime",
    default: false,
    suite: groupDefaults
  )
  /// Whether a nav-data update the system starts in the background may use a network iOS treats
  /// as metered: cellular in the Standard data mode, a personal hotspot, or Low Data Mode.
  ///
  /// Off by default: an update the pilot did not ask for waits for an unmetered network unless they
  /// allow it.
  public static let allowsBackgroundMeteredDownloads = Key<Bool>(
    "TOLD/4/allowsBackgroundMeteredDownloads",
    default: false,
    suite: groupDefaults
  )

  // MARK: Unit Preferences

  public static let weightUnit = Key<UnitMass>(
    "TOLD/3/weightUnit",
    default: .pounds,
    suite: groupDefaults
  )
  public static let fuelVolumeUnit = Key<UnitVolume>(
    "TOLD/3/fuelVolumeUnit",
    default: .gallons,
    suite: groupDefaults
  )
  public static let fuelDensityUnit = Key<UnitDensity>(
    "TOLD/3/fuelDensityUnit",
    default: .poundsPerGallon,
    suite: groupDefaults
  )
  public static let runwayLengthUnit = Key<UnitLength>(
    "TOLD/3/runwayLengthUnit",
    default: .feet,
    suite: groupDefaults
  )
  public static let distanceUnit = Key<UnitLength>(
    "TOLD/3/distanceUnit",
    default: .nauticalMiles,
    suite: groupDefaults
  )
  public static let heightUnit = Key<UnitLength>(
    "TOLD/3/heightUnit",
    default: .feet,
    suite: groupDefaults
  )
  public static let speedUnit = Key<UnitSpeed>(
    "TOLD/3/speedUnit",
    default: .knots,
    suite: groupDefaults
  )
  public static let temperatureUnit = Key<UnitTemperature>(
    "TOLD/3/temperatureUnit",
    default: .celsius,
    suite: groupDefaults
  )
  public static let pressureUnit = Key<UnitPressure>(
    "TOLD/3/pressureUnit",
    default: .inchesOfMercury,
    suite: groupDefaults
  )
}

// MARK: - Selection by leg

extension Operation {
  /// The `recordID` of the airport the app has selected for this leg, if any.
  public var selectedAirportRecordID: String? {
    switch self {
      case .takeoff: Defaults[.takeoffAirport]
      case .landing: Defaults[.landingAirport]
    }
  }

  /// The name of the runway the app has selected for this leg, if any.
  public var selectedRunwayName: String? {
    switch self {
      case .takeoff: Defaults[.takeoffRunway]
      case .landing: Defaults[.landingRunway]
    }
  }

  /// Forgets the airport and the runway selected for this leg.
  public func clearSelection() {
    switch self {
      case .takeoff:
        Defaults[.takeoffAirport] = nil
        Defaults[.takeoffRunway] = nil
      case .landing:
        Defaults[.landingAirport] = nil
        Defaults[.landingRunway] = nil
    }
  }
}

// MARK: - Measurement

public protocol DefaultUnitProvider {
  static var defaultUnit: Dimension { get }
}

extension UnitMass: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitDensity: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitVolume: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitLength: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitSpeed: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitTemperature: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension UnitPressure: DefaultUnitProvider {
  public static var defaultUnit: Dimension { baseUnit() }
}

extension Measurement: Defaults.Serializable where UnitType: Dimension & DefaultUnitProvider {
  public static var bridge: MeasurementBridge<UnitType> {
    MeasurementBridge<UnitType>()
  }
}

public struct MeasurementBridge<UnitType: Dimension & DefaultUnitProvider>: Defaults.Bridge,
  Sendable
{
  public typealias Value = Measurement<UnitType>
  public typealias Serializable = Double

  public func serialize(_ value: Value?) -> Double? {
    value?.converted(to: UnitType.defaultUnit as! UnitType).value
  }

  public func deserialize(_ object: Double?) -> Value? {
    object.map { Measurement(value: $0, unit: UnitType.defaultUnit as! UnitType) }
  }
}

// MARK: - Unit Types

public struct UnitMassBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitMass
  public typealias Serializable = String

  public func serialize(_ value: UnitMass?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitMass? {
    switch object {
      case "lb": return .pounds
      case "kg": return .kilograms
      default: return nil
    }
  }
}

public struct UnitVolumeBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitVolume
  public typealias Serializable = String

  public func serialize(_ value: UnitVolume?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitVolume? {
    switch object {
      case "gal": return .gallons
      case "L": return .liters
      default: return nil
    }
  }
}

public struct UnitDensityBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitDensity
  public typealias Serializable = String

  public func serialize(_ value: UnitDensity?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitDensity? {
    switch object {
      case "lb/gal": return .poundsPerGallon
      case "kg/L": return .kilogramsPerLiter
      default: return nil
    }
  }
}

public struct UnitLengthBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitLength
  public typealias Serializable = String

  public func serialize(_ value: UnitLength?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitLength? {
    switch object {
      case "ft": return .feet
      case "m": return .meters
      case "nmi": return .nauticalMiles
      case "km": return .kilometers
      case "mi": return .miles
      default: return nil
    }
  }
}

public struct UnitSpeedBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitSpeed
  public typealias Serializable = String

  public func serialize(_ value: UnitSpeed?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitSpeed? {
    switch object {
      case "kn", "kt": return .knots
      case "km/h": return .kilometersPerHour
      case "mph": return .milesPerHour
      default: return nil
    }
  }
}

public struct UnitTemperatureBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitTemperature
  public typealias Serializable = String

  public func serialize(_ value: UnitTemperature?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitTemperature? {
    switch object {
      case "°C": return .celsius
      case "°F": return .fahrenheit
      default: return nil
    }
  }
}

public struct UnitPressureBridge: Defaults.Bridge, Sendable {
  public typealias Value = UnitPressure
  public typealias Serializable = String

  public func serialize(_ value: UnitPressure?) -> String? {
    value?.symbol
  }

  public func deserialize(_ object: String?) -> UnitPressure? {
    switch object {
      case "inHg": return .inchesOfMercury
      case "hPa": return .hectopascals
      default: return nil
    }
  }
}

extension UnitMass: Defaults.Serializable {
  public static let bridge = UnitMassBridge()
}

extension UnitVolume: Defaults.Serializable {
  public static let bridge = UnitVolumeBridge()
}

extension UnitDensity: Defaults.Serializable {
  public static let bridge = UnitDensityBridge()
}

extension UnitLength: Defaults.Serializable {
  public static let bridge = UnitLengthBridge()
}

extension UnitSpeed: Defaults.Serializable {
  public static let bridge = UnitSpeedBridge()
}

extension UnitTemperature: Defaults.Serializable {
  public static let bridge = UnitTemperatureBridge()
}

extension UnitPressure: Defaults.Serializable {
  public static let bridge = UnitPressureBridge()
}

// MARK: - SwiftData

extension PersistentIdentifier: Defaults.Serializable {}

/// The airport an identifier names: its ``Airport/recordID``, or one of its ``Airport/aliases``
/// when the identifier was stored from an earlier dataset.
public func findAirport(for airportID: String?, in context: ModelContext) throws -> Airport? {
  guard let airportID else { return nil }
  let airportFetchDescriptor = FetchDescriptor<Airport>(
    predicate: #Predicate { $0.recordID == airportID }
  )
  let airports = try context.fetch(airportFetchDescriptor)
  if airports.count == 1 { return airports.first }

  let aliasFetchDescriptor = FetchDescriptor<AirportAlias>(
    predicate: #Predicate { $0.alias == airportID }
  )
  return try context.fetch(aliasFetchDescriptor).first?.airport
}

public func findAirportAndRunway(airportID: String?, runwayID: String?, in context: ModelContext)
  throws -> (Airport?, Runway?)
{
  guard let airport = try findAirport(for: airportID, in: context) else {
    return (nil, nil)
  }
  guard let runwayID else { return (airport, nil) }
  let runway = airport.runways.first(where: { $0.name == runwayID })
  return (airport, runway)
}

// MARK: - Performance Settings

extension Defaults.Keys {
  /// What the pilot adds to the manual's figures.
  ///
  /// A contaminated runway never takes less of a margin than a dry one, whatever the settings say.
  public static var performancePolicies: PerformancePolicies {
    .init(
      safetyFactorDry: Defaults[.safetyFactorDry],
      safetyFactorContaminated: max(
        Defaults[.safetyFactorDry],
        Defaults[.safetyFactorContaminated]
      ),
      VREFAdditive: Defaults[.VREFAdditive]
    )
  }

  /// A calculator for the airplane, performance model and policies the pilot has chosen.
  public static var performanceCalculator: PerformanceCalculator {
    .init(
      aircraft,
      policies: performancePolicies,
      useRegressionModel: Defaults[.useRegressionModel]
    )
  }
}
