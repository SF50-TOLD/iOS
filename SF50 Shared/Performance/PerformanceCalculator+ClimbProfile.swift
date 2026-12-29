public import Foundation

extension PerformanceCalculator {
  /// The SF50's climb on each of its schedules, through a column of atmosphere.
  public func climbProfile(weight: Measurement<UnitMass>, through levels: [ClimbLevel])
    -> ClimbProfile
  {
    climbProfile(
      .init(loadout: .init(weight: weight), schedules: ClimbSchedule.allSF50, levels: levels)
    )
  }
}
