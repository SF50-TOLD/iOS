import Foundation

/// Something to say beside the figures of a takeoff, landing or climb.
public enum ReportNote: Sendable, Hashable {
  /// A note of the package's.
  case package(PerformanceNote)

  /// The total distance includes an estimate of what the runway's slope changes it by.
  case estimatedSlope

  /// The ground run includes an estimate of what the unpaved runway adds to it.
  case estimatedUnpavedGroundRun

  /// The total distance has no ground run beside it, because the runway is unpaved.
  case noUnpavedGroundRun

  /// Whether the note tells the pilot to act or to rely on a figure less.
  public var isCaution: Bool {
    switch self {
      case .package(let note): note.isCaution
      case .estimatedSlope, .estimatedUnpavedGroundRun, .noUnpavedGroundRun: false
    }
  }

  /// Whether the note goes under the figures it is about, on screen and in a printed report.
  public var accompaniesFigures: Bool {
    switch self {
      case .package(let note): note.qualifiesFigures
      case .estimatedSlope, .estimatedUnpavedGroundRun, .noUnpavedGroundRun: true
    }
  }

  /// Whether the note is counted beside the link to all of them.
  ///
  /// Those that come with every takeoff or most runways would keep the count from ever being zero.
  public var isCounted: Bool {
    switch self {
      case .package(let note): !note.isRoutine
      case .estimatedSlope, .estimatedUnpavedGroundRun, .noUnpavedGroundRun: false
    }
  }

  /// The note in words, in the pilot's preferred units.
  public var preferredDescription: String {
    switch self {
      case .package(let note): note.preferredDescription
      case .estimatedSlope:
        String(
          localized:
            "The AFM has no slope correction for total distance. This one includes the ground run’s as an estimate.",
          bundle: .sharedFramework
        )
      case .estimatedUnpavedGroundRun:
        String(
          localized:
            "The AFM has no ground run correction for an unpaved runway. This one includes the total distance’s as an estimate.",
          bundle: .sharedFramework
        )
      case .noUnpavedGroundRun:
        String(
          localized: "The AFM gives only the total distance for an unpaved runway.",
          bundle: .sharedFramework
        )
    }
  }

  /// The notes to show beside a ground run and a total distance.
  fileprivate static func shown(
    from notes: [PerformanceNote],
    besideRun run: ReportFigure<UnitLength>,
    distance: ReportFigure<UnitLength>
  ) -> [Self] {
    let lacksUnpavedRun = run.value.nominal == nil && distance.isForUnpavedRunway
    var shown = notes.filter { $0.isShown && !(lacksUnpavedRun && $0.isAboutUnsupportedRun) }
      .map(Self.package)
    if lacksUnpavedRun { shown.append(.noUnpavedGroundRun) }
    if run.hasEstimatedUnpavedSurface { shown.append(.estimatedUnpavedGroundRun) }
    if distance.hasEstimatedSlope { shown.append(.estimatedSlope) }
    return shown
  }
}

extension TakeoffReport {
  /// What the app says beside the figures.
  public var shownNotes: [ReportNote] {
    ReportNote.shown(from: notes, besideRun: results.takeoffRun, distance: results.takeoffDistance)
  }
}

extension LandingReport {
  /// What the app says beside the figures.
  public var shownNotes: [ReportNote] {
    ReportNote.shown(from: notes, besideRun: results.landingRun, distance: results.landingDistance)
  }
}

extension ReportFigure<UnitLength> {
  private static let slopeSteps: Set<PerformanceAdjustment.Kind> = [.uphillSlope, .downhillSlope]

  private static let unpavedSteps: Set<PerformanceAdjustment.Kind> = [
    .unpavedSurface, .wetUnpavedSurface
  ]

  /// Whether the length is corrected for an unpaved runway.
  fileprivate var isForUnpavedRunway: Bool {
    breakdown?.adjustments.contains { Self.unpavedSteps.contains($0.kind) } ?? false
  }

  /// Whether what an unpaved runway adds to the length is an estimate.
  fileprivate var hasEstimatedUnpavedSurface: Bool { hasEstimate(of: Self.unpavedSteps) }

  /// Whether what the runway's slope changes the length by is an estimate.
  fileprivate var hasEstimatedSlope: Bool { hasEstimate(of: Self.slopeSteps) }

  /// Whether one of some kinds of correction is an estimate.
  ///
  /// A length by runway condition code is computed from the dry one, which has the corrections in it.
  private func hasEstimate(of steps: Set<PerformanceAdjustment.Kind>) -> Bool {
    guard let figure, let breakdown else { return false }
    let estimates = figure.statusContributions
      .filter { $0.kind == .modifier && $0.status == .estimated }
      .map(\.name)
    return (breakdown.adjustments + breakdown.components).contains {
      steps.contains($0.kind) && estimates.contains($0.name)
    }
  }
}

extension PerformanceNote {
  /// Whether the note says only that there is no ground run for the runway chosen.
  fileprivate var isAboutUnsupportedRun: Bool {
    guard case .noFigure(.unsupportedSelection, _) = kind else { return false }
    return fields == [.takeoffRun] || fields == [.landingRun]
  }

  /// Whether the note comes with every takeoff or with most runways.
  fileprivate var isRoutine: Bool {
    switch kind {
      case .configurationNote(let note): note.isUnapplied
      case .levelRunwayLength(_, isAdverse: false): true
      default: false
    }
  }
}
