import SF50_Shared
import SwiftUI

/// Why a procedure's terrain profile could not be plotted, in terms a pilot can act on.
///
/// A path stops the moment the climb model has no gradient, and until now every reason read the
/// same: "the path could not be computed". Conditions the charts never covered and a hole in the
/// charts are different problems — the first is answered by flying the procedure at a weight or
/// temperature the book covers, the second cannot be answered at all — so they are told apart.
enum PathFailure: Equatable {

  /// The climb model answered for every altitude, so whatever stopped the path was the
  /// procedure's own geometry rather than the performance data.
  case procedure

  /// The conditions at `altitude` sit off the end of the climb charts.
  case outsideCharts(altitude: Measurement<UnitLength>)

  /// The aircraft is heavier than the heaviest weight in the climb charts.
  case tooHeavy(heaviestCharted: Measurement<UnitMass>)

  /// The charts cover the conditions at `altitude` but carry no figure there.
  case chartGap(altitude: Measurement<UnitLength>)

  /// The aircraft can't climb through `altitude` in these conditions.
  case noClimb(altitude: Measurement<UnitLength>)

  /// The title the section shows.
  var title: LocalizedStringKey {
    switch self {
      case .procedure: "Unable to Plot"
      case .outsideCharts, .tooHeavy: "Outside the Charts"
      case .chartGap: "No Climb Data"
      case .noClimb: "No Climb"
    }
  }

  /// What the section says under the title.
  var message: Text {
    switch self {
      case .procedure:
        Text("The path for this procedure could not be computed.")
      case .outsideCharts(let altitude):
        Text(
          "The climb charts do not cover these conditions at \(altitude.asHeight, format: .height). Nothing is plotted above that.",
          comment: "The altitude is where the climb ran off the charts, e.g. “24,000 ft”."
        )
      case .tooHeavy(let heaviestCharted):
        Text(
          "The climb charts stop at \(heaviestCharted.asWeight, format: .weight), and this aircraft is heavier.",
          comment: "The weight is the heaviest the climb charts cover, e.g. “6,000 lb”."
        )
      case .chartGap(let altitude):
        Text(
          "The climb charts carry no figure at \(altitude.asHeight, format: .height), although they cover these conditions either side of it.",
          comment: "The altitude is where the charts have a gap, e.g. “24,000 ft”."
        )
      case .noClimb(let altitude):
        Text(
          "The regression model gives this aircraft no climb at \(altitude.asHeight, format: .height) in these conditions.",
          comment: "The altitude is where the climb gradient falls to nothing, e.g. “24,000 ft”."
        )
    }
  }

  /// Reads the climb profile across the altitudes a path had to cross, and reports what stopped
  /// it.
  ///
  /// The profile is the thing that stops a path: the steppers give up exactly when it has no
  /// gradient. Where a segment's chart runs out they carry on with a later segment's, so a climb
  /// stalls only where the schedule's final segment has no figure, and that is the chart read
  /// here. Where it answers for the whole band, nothing about the performance data explains the
  /// failure and the procedure itself is named instead.
  init(
    climbProfile: ClimbProfile?,
    plan: ProcedurePathGenerator.ClimbPlan,
    from bottom: Measurement<UnitLength>,
    to top: Measurement<UnitLength>
  ) {
    guard let climbProfile, let schedule = plan.segments.last?.schedule else {
      self = .procedure
      return
    }
    guard let gap = climbProfile.firstGradientGap(from: bottom, to: top, schedule: schedule) else {
      self =
        climbProfile.lowestAltitudeWithoutClimb(from: bottom, to: top, schedule: schedule)
        .map(Self.noClimb) ?? .procedure
      return
    }

    if let heaviestCharted = climbProfile.exceededWeight(for: schedule) {
      self = .tooHeavy(heaviestCharted: heaviestCharted)
      return
    }

    switch gap.reason {
      case .offscaleLow, .offscaleHigh: self = .outsideCharts(altitude: gap.altitude)
      default: self = .chartGap(altitude: gap.altitude)
    }
  }
}
