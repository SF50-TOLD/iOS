import Defaults
import MeasurementKit
import SF50_Shared
import SwiftUI

// MARK: - Breakdown Section

struct BreakdownSection: View {
  let title: String
  let distance: ReportFigure<UnitLength>
  let request: RunwayRequest
  var maximum: Measurement<UnitLength>?

  @Default(.runwayLengthUnit)
  private var runwayLengthUnit

  @Default(.VREFAdditive)
  private var VREFAdditive

  var body: some View {
    Section(title) {
      if let breakdown = distance.breakdown {
        LabeledContent("Base Distance") {
          Text(length(breakdown.base).converted(to: runwayLengthUnit), format: .length)
            .foregroundStyle(.secondary)
        }

        ForEach(Array(breakdown.steps.enumerated()), id: \.offset) { _, adjustment in
          LabeledContent {
            Text(
              length(adjustment.after - adjustment.before).converted(to: runwayLengthUnit),
              format: .length(plusSign: true)
            )
          } label: {
            Text(adjustment.localizedDescription(for: request, VREFAdditive: VREFAdditive))
          }
        }
      }

      LabeledContent(title) {
        InterpolationView(value: distance.reading, maximum: maximum) { distance in
          Text(distance.converted(to: runwayLengthUnit), format: .length)
            .bold()
        } displayUncertainty: { uncertainty in
          Text("±\(uncertainty.converted(to: runwayLengthUnit), format: .length)")
        }
      }
    }
  }

  /// A number of a breakdown, which is in the unit the figure is.
  private func length(_ number: Double) -> Measurement<UnitLength> {
    .init(value: number, unit: distance.value.nominalOrClamped?.unit ?? .feet)
  }
}

extension Breakdown {
  /// The adjustments, with those that follow each other for the same reason made into one.
  ///
  /// The length on a contaminated runway takes several steps, none of which means much alone.
  fileprivate var steps: [PerformanceAdjustment] {
    adjustments.reduce(into: []) { steps, adjustment in
      if let last = steps.last, last.kind == adjustment.kind, last.kind != .other {
        steps[steps.count - 1] = last.followed(by: adjustment)
      } else {
        steps.append(adjustment)
      }
    }
  }
}

extension PerformanceAdjustment {
  fileprivate func followed(by next: Self) -> Self {
    .init(
      kind: kind,
      identity: identity,
      name: name,
      label: label,
      before: before,
      after: next.after
    )
  }
}

// MARK: - Notes Section

struct NotesSection: View {
  let notes: [ReportNote]

  var body: some View {
    Section("Notes") {
      ForEach(Array(sortedNotes.enumerated()), id: \.offset) { _, note in
        NoteRow(note: note)
      }
    }
  }

  private var sortedNotes: [ReportNote] {
    notes.filter(\.isCaution) + notes.filter { !$0.isCaution }
  }
}

/// The notes that go under the figures they are about, cautions first.
struct FigureNotesView: View {
  let notes: [ReportNote]

  var body: some View {
    ForEach(Array(notes.filter(\.accompaniesFigures).enumerated()), id: \.offset) { _, note in
      NoteRow(note: note)
    }
  }
}

private struct NoteRow: View {
  let note: ReportNote

  var body: some View {
    HStack(alignment: .top, spacing: 8) {
      Image(systemName: note.isCaution ? "exclamationmark.triangle" : "info.circle")
        .accessibilityLabel(note.isCaution ? "Warning" : "Info")
        .foregroundStyle(note.isCaution ? .red : .secondary)
      Text(note.preferredDescription)
        .foregroundStyle(note.isCaution ? .red : .secondary)
    }
    .font(.subheadline)
  }
}

// MARK: - Previews

#Preview {
  let
    runway = RunwayInput(
      id: "30",
      elevation: .init(value: 5, unit: .feet),
      trueHeading: .init(value: 317, unit: .degrees),
      gradient: 0.01,
      length: .init(value: 2621, unit: .feet),
      takeoffRun: nil,
      takeoffDistance: nil,
      landingDistance: nil,
      notam: nil,
      airportVariation: .init(value: -13, unit: .degrees)
    ),
    request = RunwayRequest(
      .takeoff,
      on: runway,
      conditions: .init(
        windDirection: .init(value: 317, unit: .degrees),
        windSpeed: .init(value: 8, unit: .knots)
      ),
      configuration: .init(
        weight: .init(value: 6100, unit: .pounds),
        flapSetting: .flaps50
      )
    ),
    report = PerformanceCalculator(
      .g2Plus,
      policies: .init(safetyFactorDry: 1.67),
      useRegressionModel: true
    )
    .takeoff(request)

  return List {
    BreakdownSection(
      title: String(localized: "Ground Run"),
      distance: report.results.takeoffRun,
      request: request
    )
    NotesSection(notes: report.shownNotes)
  }
}
