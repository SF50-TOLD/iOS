# Performance Calculation Overview

Understanding how SF50 TOLD calculates aircraft performance.

## Overview

SF50 TOLD calculates takeoff, landing and climb performance from the SF50 Vision Jet Aircraft
Flight Manual (AFM). The calculation is the AircraftPerformance package's, and the data is the SF50
package of AircraftData. This framework says which airplane is flying, how it is loaded and what the
pilot's policies are, and puts the package's figures and notes into the app's terms.

![Performance Calculation Pipeline](performance-calculation-pipeline)

## Input

| Type | Role |
|------|------|
| ``SF50Variant`` | The airplane, which decides the performance data it flies on |
| ``Conditions`` | Temperature, altimeter setting, wind direction and speed |
| ``Configuration`` | Weight and flap setting, with ice in the flap setting |
| ``RunwayInput`` | Elevation, gradient, surface type, declared distances |
| ``NOTAMInput`` | Runway contamination, shortening and obstacles |
| ``PerformancePolicies`` | Safety factors and the VREF additive |

``SF50Variant`` maps a generation and the updated thrust schedule to one of the package's
configurations. ``FlapSetting`` maps to the choices the package offers for a landing. The SF50's
takeoff data is for one flap setting, so a takeoff sends no choice.

## Tables and Equations

The pilot chooses between two models, and ``PerformanceCalculator`` takes the choice as
`useRegressionModel`:

- **Tabular** reads the AFM tables and interpolates between printed values. Where the tables give no
  value, there is no figure. A light airplane's distances may be read at the lightest printed weight,
  because that makes them longer. Such a figure is marked as offscale.
- **Regression** reads equations fitted to the same tables. It extrapolates beyond them as far as the
  data allows, and falls back to the table for a figure that has no equation.

## Corrections

A length starts from its base value, and each correction is recorded as a
``PerformanceAdjustment`` in its ``Breakdown``:

1. Corrections for wind, slope and an unpaved surface are shares of the base value, added together.
   The AFM corrects only the ground run for slope. A total distance is given what an adverse slope
   adds to the ground run, as an estimate. For an unpaved surface the AFM corrects only the total
   distance. What follows from that depends on the model:
   - Tabular gives a total distance no credit for a favorable slope, and has no ground run on an
     unpaved surface.
   - Regression also takes off the total distance what a favorable slope takes off the ground run, and
     adds to an unpaved ground run what the surface adds to the total distance. Both are estimates.
2. A contaminated runway's length is read for the corrected dry run.
3. A landing is lengthened for the speed flown above VREF.
4. The safety factor comes last. The contaminated factor applies to takeoffs and landings on a
   contaminated runway, and is never less than the dry one. Landing distances by runway condition
   code already carry a margin and take none.

Consecutive steps of one kind are shown to the pilot as one.

## Uncertainty

A figure is a ``Value``:

- ``Value/value(_:)`` is a figure from the tables.
- ``Value/valueWithUncertainty(_:uncertainty:)`` is a figure from an equation. The uncertainty is one
  standard deviation, not a limit on the error, and it grows beyond the tables.
- ``Value/offscaleHigh(clamped:)`` and ``Value/offscaleLow(clamped:)`` say that the conditions are
  beyond the tables. They carry a figure where one was read at the edge.
- ``Value/notAvailable`` says that the AFM has no figure.

``ReportFigure/reading`` turns a report's figure into the value a readout shows. Use
``Value/nominalOrClamped`` where a conservative substitute is an acceptable answer, and
``Value/nominal`` where only a figure the model stands behind will do.

## Notes

A report's ``PerformanceNote`` values say what its figures can't: that a dry length was given for a
wet runway, that an operating limit is exceeded, or that a figure was extrapolated.

`shownNotes` of a report gives them as the app shows them, as ``ReportNote`` values:

- ``ReportNote/package(_:)`` is a note of the package's about a figure the app shows.
- ``ReportNote/estimatedSlope`` says that a total distance includes an estimate for the slope.
- ``ReportNote/estimatedUnpavedGroundRun`` says that a ground run includes an estimate for the
  unpaved surface.
- ``ReportNote/noUnpavedGroundRun`` says why a total distance has no ground run beside it.

``ReportNote/accompaniesFigures`` picks out those that go under the figures, and
``ReportNote/preferredDescription`` words them for the pilot, in their units.

The widget and Siri have no room for a note, so ``RunwayPerformance`` leaves out what
can't be relied on without one:

- a dry length given for a runway that isn't dry
- a contaminated length that is a lower limit
- every length and climb gradient where the airport's elevation is outside the AFM's limits

It keeps a figure an equation extrapolates beyond the AFM's data.

## Using the Calculator

```swift
let calculator = PerformanceCalculator(
    .g2Plus,
    policies: .init(safetyFactorDry: 1.25, safetyFactorContaminated: 1.5),
    useRegressionModel: true
)
let report = calculator.landing(
    .init(.landing, on: runway, conditions: conditions, configuration: configuration)
)

let distance = report.results.landingDistance.reading
let notes = report.shownNotes.filter(\.accompaniesFigures).map(\.preferredDescription)
```

## See Also

- ``SF50Variant``
- ``SF50Limitations``
- ``RunwayPerformanceService``
- <doc:ClimbProfileAndTerrainAnalysis>
