import Foundation

/// Aircraft flap configuration settings.
///
/// The SF50 Vision Jet has three flap positions (Up, 50%, 100%) which affect takeoff and landing
/// performance. Ice protection variants account for the performance penalty when the ice
/// protection system is active.
public enum FlapSetting: String, CaseIterable, Sendable {
  /// Flaps up (clean configuration)
  case flapsUp
  /// Flaps up with ice protection
  case flapsUpIce
  /// Flaps 50% deflection
  case flaps50
  /// Flaps 50% with ice protection
  case flaps50Ice
  /// Flaps 100% deflection
  case flaps100

  /// The setting as the SF50's performance data names it.
  var choices: Choices {
    switch self {
      case .flapsUp: [.flaps: "up"]
      case .flapsUpIce: [.flaps: "up", .airframeIce: "contaminated"]
      case .flaps50: [.flaps: "50"]
      case .flaps50Ice: [.flaps: "50", .airframeIce: "contaminated"]
      case .flaps100: [.flaps: "100"]
    }
  }
}
