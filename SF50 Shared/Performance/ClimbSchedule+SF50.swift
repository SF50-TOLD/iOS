extension ClimbSchedule {
  /// Every schedule the SF50's manuals have climb data for, with and without ice.
  static let allSF50: [Self] =
    [.takeoff]
    + [false, true].flatMap { [.enrouteObstacle(antiIce: $0), .enroute(antiIce: $0)] }

  /// The takeoff climb at Vx, whose data doesn't depend on anti-ice.
  public static let takeoff = Self(phase: .takeoff)

  /// The en route climb at the best angle, for clearing obstacles.
  public static func enrouteObstacle(antiIce: Bool) -> Self {
    .init(choices: [.climbSchedule: "obstacle", .antiIce: antiIce ? "on" : "off"])
  }

  /// The normal en route climb.
  ///
  /// The manuals give this climb with ice on the airframe rather than with anti-ice on.
  public static func enroute(antiIce: Bool) -> Self {
    .init(
      choices: antiIce
        ? [.climbSchedule: "normal", .airframeIce: "contaminated"]
        : [.climbSchedule: "normal", .antiIce: "off"]
    )
  }
}
