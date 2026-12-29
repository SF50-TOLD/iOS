import AircraftData

/// An SF50 with everything about the airframe that decides which performance data it flies on.
public enum SF50Variant: Sendable, Hashable, CaseIterable {
  /// A first-generation airplane.
  case g1
  /// A second-generation airplane, with or without the thrust schedule of SB5X-72-01.
  case g2(updatedThrustSchedule: Bool)
  /// A G2+.
  case g2Plus
  /// A third-generation airplane.
  case g3

  public static var allCases: [Self] {
    [.g1, .g2(updatedThrustSchedule: false), .g2(updatedThrustSchedule: true), .g2Plus, .g3]
  }

  /// The airplane the performance models compute for.
  ///
  /// A G3, and a G2 with the updated thrust schedule, fly on the G2+ data.
  public var performanceAircraft: Aircraft {
    switch self {
      case .g1: SF50Package.g1
      case .g2(updatedThrustSchedule: false): SF50Package.g2
      case .g2(updatedThrustSchedule: true), .g2Plus, .g3: SF50Package.g2Plus
    }
  }

  /// The operating limitations of the airplane's flight manual.
  public var limitations: SF50Limitations { .init(performanceAircraft.limitations) }

  /// The airplane the stored settings describe.
  ///
  /// - Parameters:
  ///   - generation: The generation chosen, or `nil` before the pilot has chosen one.
  ///   - updatedThrustSchedule: Whether SB5X-72-01 has been completed.
  public init(generation: SF50Generation?, updatedThrustSchedule: Bool) {
    self =
      switch generation {
        case .g1: .g1
        case .g2: .g2(updatedThrustSchedule: updatedThrustSchedule)
        case .g2Plus: .g2Plus
        case .g3: .g3
        case nil: updatedThrustSchedule ? .g2Plus : .g2(updatedThrustSchedule: false)
      }
  }
}

/// The SF50 data built into the app, read when it is first used.
private enum SF50Package {
  static let
    g1 = aircraft("g1"),
    g2 = aircraft("g2"),
    g2Plus = aircraft("g2+")

  private static let package: PerformancePackage = {
    do {
      return try AircraftCatalog(bundles: AircraftData.bundles).package("sf50")
    } catch {
      fatalError("The app is built without readable SF50 performance data: \(error)")
    }
  }()

  private static func aircraft(_ configuration: ConfigurationID) -> Aircraft {
    do {
      return try Aircraft(package: package, configuration: configuration)
    } catch {
      fatalError("The SF50 performance data has no \(configuration.rawValue) configuration")
    }
  }
}
