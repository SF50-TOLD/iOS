import Defaults
public import Foundation
import MeasurementKit

// MARK: - Which notes to show

extension PerformanceNote {
  /// The figures the app shows, in the order it lists them.
  private static let shownFields: [ReportField] = [
    .Vref, .takeoffRun, .landingRun, .takeoffDistance, .landingDistance, .takeoffClimbGradient,
    .climbGradient, .climbRate, .climbSpeed, .meetsGoAroundClimbGradient
  ]

  /// The figures that are lengths of runway.
  static let lengths: Set<ReportField> = [
    .takeoffRun, .landingRun, .takeoffDistance, .landingDistance
  ]

  /// Whether the note is about a figure the app shows, and says what its readout doesn't.
  public var isShown: Bool {
    guard fields.isEmpty || !shownFields.isEmpty else { return false }
    return switch kind {
      case .runwayNotChecked, .choiceNotUsed, .runwayConditionLengthSubstituted,
        .assumed(.steadyWind):
        false
      // VREF and climb gradients are the same whatever is on the runway.
      case .runwayConditionNotApplied(_, let isOfSize, _): isOfSize
      // Whether a go-around climbs well enough has a note of its own.
      case .noFigure: shownFields != [.meetsGoAroundClimbGradient]
      case .dataNotApproved(let statuses, let documents):
        statuses != [.estimated] || !documents.isEmpty
      default: true
    }
  }

  /// Whether the note tells the pilot to act or to rely on a figure less.
  ///
  /// A bound on the safe side of the true value calls for neither.
  public var isCaution: Bool { severity == .warning && !isConservativeBound }

  /// Whether the figures the note is about aren't to be shown without it.
  ///
  /// A dry figure given for a wet runway and a figure beyond an operating limit look like any other.
  /// A length longer than the runway, an unmet climb gradient and a figure that is missing are plain
  /// from the readouts themselves.
  public var qualifiesFigures: Bool {
    guard isShown, isCaution else { return false }
    return switch kind {
      case .lengthExceedsAvailable, .insufficientClimbGradient, .obstacleWithinTakeoffDistance,
        .doesNotMeetGoAroundGradient, .noFigure, .noLengthForCondition,
        .offscale(_, _, isExtrapolated: false), .obstacleNotChecked, .goAroundNotChecked:
        false
      default: true
    }
  }

  private var shownFields: [ReportField] { Self.shownFields.filter(fields.contains) }

  private var isAboutLengths: Bool { !fields.isDisjoint(with: Self.lengths) }

  private var isConservativeBound: Bool {
    switch kind {
      case .valueIsBound(.upperBound): isAboutLengths
      case .valueIsBound(.lowerBound): !isAboutLengths && !fields.contains(.Vref)
      default: false
    }
  }
}

// MARK: - Wording

extension PerformanceNote {
  /// The note in words, in the pilot's preferred units.
  public var preferredDescription: String {
    switch kind {
      case let .offscale(direction, inputs, isExtrapolated):
        offscaleDescription(direction, inputs, isExtrapolated: isExtrapolated)
      case let .inputHeld(variable, value, heldAt, _):
        inputHeldDescription(variable, value: value, heldAt: heldAt)
      case .limitExceeded(let exceedance):
        description(of: exceedance) ?? message(in: .preferred)
      case .noFigure:
        String(
          localized: "The AFM has no data for these conditions: \(figureNames).",
          bundle: .sharedFramework,
          comment: "The argument lists figures, e.g. “ground run and total distance”."
        )
      case .noLengthForCondition(.rwyCC(let code), .notByConditionCode):
        String(
          localized:
            "The AFM publishes nothing for condition code \(code, format: .number) on this surface: \(figureNames).",
          bundle: .sharedFramework,
          comment: "The second argument lists figures, e.g. “ground run and total distance”."
        )
      case .goAroundNotChecked:
        String(
          localized:
            "The AFM doesn’t say whether a go-around meets the required climb gradient in these conditions.",
          bundle: .sharedFramework
        )
      case .valueIsBound(let status): boundDescription(isUpper: status == .upperBound)
      case .correctionBeyondData:
        String(
          localized: "Corrected for more than the AFM has data for: \(figureNames).",
          bundle: .sharedFramework,
          comment: "The argument lists figures, e.g. “ground run and total distance”."
        )
      case .dataNotApproved(_, let documents): unapprovedDescription(documents)
      case .levelRunwayLength(_, let isAdverse): levelRunwayDescription(isAdverse: isAdverse)
      case .configurationNote(let note) where note.isUnapplied:
        String(
          localized: "Not included in the \(figureNames): \(note.subject).",
          bundle: .sharedFramework,
          comment:
            "The first argument lists figures, e.g. “ground run and total distance”. The second is an effect on them, e.g. “rolling takeoff lengthens the takeoff distance”."
        )
      case .configurationNote(let note) where note.text == nil:
        String(
          localized: "See the AFM about \(note.subject).",
          bundle: .sharedFramework,
          comment: "The argument is a subject, e.g. “unpaved runway”."
        )
      default: message(in: .preferred)
    }
  }

  private var figureNames: String {
    shownFields.map(Self.name(of:)).formatted(.list(type: .and))
  }

  private static func name(of field: ReportField) -> String {
    switch field {
      case .Vref: "VREF"
      case .takeoffRun, .landingRun: .init(localized: "ground run", bundle: .sharedFramework)
      case .takeoffDistance, .landingDistance:
        .init(localized: "total distance", bundle: .sharedFramework)
      case .takeoffClimbGradient, .climbGradient:
        .init(localized: "climb gradient", bundle: .sharedFramework)
      case .climbRate: .init(localized: "climb rate", bundle: .sharedFramework)
      case .climbSpeed: .init(localized: "climb speed", bundle: .sharedFramework)
      default: .init(localized: "go-around climb", bundle: .sharedFramework)
    }
  }

  private static func name(of variable: Variable) -> String {
    switch variable {
      case .weight: .init(localized: "Weight", bundle: .sharedFramework)
      case .zeroFuelWeight: .init(localized: "Zero-fuel weight", bundle: .sharedFramework)
      case .fuel: .init(localized: "Fuel", bundle: .sharedFramework)
      case .altitude: .init(localized: "Pressure altitude", bundle: .sharedFramework)
      case .airportElevation: .init(localized: "Airport elevation", bundle: .sharedFramework)
      case .temperature: .init(localized: "Temperature", bundle: .sharedFramework)
      case .headwind: .init(localized: "Headwind", bundle: .sharedFramework)
      case .tailwind: .init(localized: "Tailwind", bundle: .sharedFramework)
      case .slope: .init(localized: "Runway slope", bundle: .sharedFramework)
      case .depth: .init(localized: "Contaminant depth", bundle: .sharedFramework)
      default: variable.rawValue
    }
  }

  private func offscaleDescription(
    _ direction: Offscale,
    _ inputs: [OffscaleInput],
    isExtrapolated: Bool
  ) -> String {
    let causes = inputs.map { beyondData($0.variable, $0.nearest, isAbove: direction == .high) }
    let outcome =
      isExtrapolated
      ? String(
        localized: "Extrapolated: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
      : String(
        localized: "Not available: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
    let unnamedCause = String(
      localized: "These conditions are beyond the AFM’s data.",
      bundle: .sharedFramework
    )
    return ((causes.isEmpty ? [unnamedCause] : causes) + [outcome]).joined(separator: " ")
  }

  private func inputHeldDescription(
    _ variable: Variable,
    value: Quantity,
    heldAt: Quantity
  ) -> String {
    let cause = beyondData(variable, heldAt, isAbove: value.value > heldAt.value)
    let outcome = String(
      localized: "Shown for that value: \(figureNames).",
      bundle: .sharedFramework,
      comment: "The argument lists figures, e.g. “ground run and total distance”."
    )
    return "\(cause) \(outcome)"
  }

  private func beyondData(_ variable: Variable, _ nearest: Quantity, isAbove: Bool) -> String {
    let name = Self.name(of: variable), edge = nearest.preferredDescription(of: variable)
    return isAbove
      ? String(
        localized: "\(name) is above the AFM’s highest, \(edge).",
        bundle: .sharedFramework,
        comment: "E.g. “Weight is above the AFM’s highest, 6,000 lb.”"
      )
      : String(
        localized: "\(name) is below the AFM’s lowest, \(edge).",
        bundle: .sharedFramework,
        comment: "E.g. “Weight is below the AFM’s lowest, 4,500 lb.”"
      )
  }

  /// The exceedance in words, or `nil` where it isn't of a value past its limit.
  private func description(of exceedance: LimitExceedance) -> String? {
    guard case let .value(value, bound, unit, _, _) = exceedance.excess, value != bound else {
      return nil
    }
    let variable = Variable(rawValue: exceedance.variable), name = Self.name(of: variable),
      limit = Quantity(value: bound, unit: .init(rawValue: unit))
        .preferredDescription(of: variable)
    return value > bound
      ? String(
        localized: "\(name) is above the limit of \(limit).",
        bundle: .sharedFramework,
        comment: "E.g. “Tailwind is above the limit of 10 kts.”"
      )
      : String(
        localized: "\(name) is below the limit of \(limit).",
        bundle: .sharedFramework,
        comment: "E.g. “Temperature is below the limit of -40°.”"
      )
  }

  private func boundDescription(isUpper: Bool) -> String {
    isUpper
      ? String(
        localized: "Given as an upper limit, so the true value may be lower: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
      : String(
        localized: "Given as a lower limit, so the true value may be higher: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
  }

  private func levelRunwayDescription(isAdverse: Bool) -> String {
    isAdverse
      ? String(
        localized:
          "Given for a level runway, so the true value is higher on this slope: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
      : String(
        localized: "Given for a level runway, with no credit for this slope: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
  }

  private func unapprovedDescription(_ documents: [String]) -> String {
    documents.isEmpty
      ? String(
        localized: "From data that isn’t FAA-approved: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The argument lists figures, e.g. “ground run and total distance”."
      )
      : String(
        localized:
          "From \(documents.formatted(.list(type: .and))), not the AFM: \(figureNames).",
        bundle: .sharedFramework,
        comment: "The first argument lists documents, the second figures."
      )
  }
}

extension PerformanceNote.Quantity {
  private static let undimensionedFormat = FloatingPointFormatStyle<Double>.number
    .precision(.fractionLength(0...2))

  /// Shows the eighths of an inch the AFM prints depths in.
  private static let depthFormat = Measurement<UnitLength>.FormatStyle.measurement(
    width: .narrow,
    usage: .asProvided,
    numberFormatStyle: .number.precision(.fractionLength(0...3))
  )

  /// The quantity in the pilot's preferred units.
  fileprivate func preferredDescription(of variable: Variable) -> String {
    if let mass = measurement(in: UnitMass.self) { return mass.asWeight.formatted(.weight) }
    if let volume = measurement(in: UnitVolume.self) {
      return volume.converted(to: Defaults[.fuelVolumeUnit]).formatted(.fuel)
    }
    if let speed = measurement(in: UnitSpeed.self) { return speed.asSpeed.formatted(.speed) }
    if let temperature = measurement(in: UnitTemperature.self) {
      return temperature.converted(to: Defaults[.temperatureUnit]).formatted(.temperature)
    }
    if let length = measurement(in: UnitLength.self) {
      return variable == .depth
        ? length.formatted(Self.depthFormat) : length.asHeight.formatted(.height)
    }
    let number = value.formatted(Self.undimensionedFormat)
    return unit.map { "\(number) \($0.rawValue)" } ?? number
  }

  private func measurement<UnitType: Dimension>(
    in _: UnitType.Type
  ) -> Measurement<UnitType>? {
    (unit?.dimension as? UnitType).map { .init(value: value, unit: $0) }
  }
}
