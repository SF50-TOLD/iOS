# Climb Profile and Terrain Analysis

Generating a climb performance profile, projecting it along an instrument procedure, and overlaying terrain and obstacle data.

## Overview

SF50 TOLD analyzes obstacle clearance along departure and missed-approach paths through a three-stage pipeline. First, a `PerformanceCalculator` turns winds aloft and aircraft weight into a `ClimbProfile` of altitude-varying climb gradients and speeds. Then `ProcedurePathGenerator` steps through the legs of an instrument procedure, using the climb profile and wind data to produce a geographic flight path with altitudes. Finally, `ProcedureTerrainPathGenerator` enriches that path with terrain elevations and obstacle heights sampled across a lateral corridor, producing a `ProcedureTerrainPath` ready for display.

## Stage 1: Generating a Climb Profile

`PerformanceCalculator/climbProfile(weight:through:)` takes the aircraft's weight and the air it climbs through, and returns a `ClimbProfile`.

### Inputs

Each `ClimbLevel` supplies the temperature, wind and altimeter setting at a given altitude. `ClimbLevel/column(for:conditions:fieldElevation:)` makes them from a winds aloft forecast and the conditions at the field. The calculator reads the climb data at every level, at its pressure altitude, from either the AFM tables or the equations fitted to them.

The charts start at 4,500 lb. For a lighter aircraft the regression model extrapolates to its weight, and the tabular model gives the 4,500 lb figures, marked as offscale; `ClimbProfile/substitutedWeight(for:)` reports that. The tabular model gives no figures for an aircraft heavier than the charts cover, or for altitudes and temperatures outside them. The regression model extrapolates there too, and `ClimbProfile/isExtrapolated(upTo:schedule:)` reports it. Its figures can fall to no climb at all, which `ClimbProfile/lowestAltitudeWithoutClimb(from:to:schedule:)` finds.

### Climb Schedules

At each altitude the calculator computes five independent climb schedules. All five are included in every `ClimbProfile`, and consumers select which `ClimbSchedule` to use for each segment of the climb:

| Schedule                    | Speed                   | Anti-Ice |
| --------------------------- | ----------------------- | -------- |
| Takeoff                     | 91 KIAS (V<sub>X</sub>) | Off      |
| Enroute obstacle            | 120 KIAS                | Off      |
| Enroute obstacle (anti-ice) | 120 KIAS                | On       |
| Enroute                     | Best rate               | Off      |
| Enroute (anti-ice)          | Best rate               | On       |

### Output

The resulting `ClimbProfile` stores an array of `ClimbProfile/Level` values sorted by altitude. Each level carries the atmospheric conditions plus a `ClimbProfile/ClimbData` (gradient, rate and airspeeds) for every schedule. The profile provides interpolation methods — `ClimbProfile/gradient(at:schedule:)` and `ClimbProfile/trueAirspeed(at:schedule:)` — that linearly interpolate between data points for any intermediate altitude, and integration methods — `ClimbProfile/altitude(after:from:schedule:)` and `ClimbProfile/distance(from:to:schedule:)` — that use trapezoidal integration over small steps to account for the altitude-varying gradient.

## Stage 2: Building a Procedure Path

`ProcedurePathGenerator` converts a sequence of instrument procedure legs into a geographic flight path with computed altitudes. It is initialized with a climb profile, climb plan, and magnetic variation, then offers two entry points:

- `ProcedurePathGenerator/departurePath(from:takeoffPoint:takeoffPointAltitudeFt:)`
- `ProcedurePathGenerator/missedApproachPath(from:startCoordinate:startAltitudeFt:)`

### Leg Resolution

Each `Leg` carries a `LegType` describing its geometry — course to fix, heading to altitude, arc to fix, and so on. The generator maps each leg to an internal strategy (fix-terminated, altitude-terminated, DME-terminated, arc, etc.) that knows how to step along it. Legs that cannot be plotted (e.g., holds or procedure turns that aren't the final leg) cause the generator to return `nil`.

### Step Engine

The generator advances along each leg in **0.1 NM ground-distance steps**, up to a safety limit of 1,000 steps per leg. At each step:

1. The current altitude is integrated from the climb profile using a trapezoidal rule over the step distance.
2. Wind correction is applied depending on navigation mode: _course_ mode maintains a fixed ground track, while _heading_ mode flies a fixed magnetic heading and lets wind drift the track.
3. The new geographic position is projected forward from the previous point.
4. The step terminates when its leg-specific condition is met (reaching a fix, altitude, DME, or distance).

### Output

The result is a `ProcedurePath` — an array of `ProcedurePath/Point` values, each carrying a coordinate, cumulative distance from the origin, computed aircraft altitude, and optional fix name and altitude restriction.

## Stage 3: Enriching with Terrain and Obstacles

`ProcedureTerrainPathGenerator` takes a `ProcedurePath` and overlays terrain and obstacle data, producing a `ProcedureTerrainPath`. The generator samples terrain elevation and queries `Obstacle` records from SwiftData within a lateral corridor (default 0.25 NM wide) centered on the flight path. Generation is asynchronous.

Each `ProcedureTerrainPath/Point` extends the flight path with two optional fields: `terrainElevationFt` (the maximum terrain elevation across the corridor at that point) and `maxObstacleHeightFt` (the tallest obstacle within the corridor). Either field is `nil` when data is not available.

### Data Availability

Terrain and obstacle data may not cover the entire path. Two computed properties summarize coverage:

- `ProcedureTerrainPath/terrainDataAvailable` — `true` when every point has a terrain elevation. A point's elevation is `nil` unless every corridor sample has one: a sample outside every terrain region is open sea and reads as sea level, while a sample in an unloaded region, on a void, or in an unreadable tile is unknown.
- `ProcedureTerrainPath/obstacleDataAvailable` — `true` when the entire path falls within the FAA Digital Obstacle File survey area, as determined by `ObstacleSurveyRegion`.

## Complete Example

```swift
// Stage 1: Build a climb profile from winds aloft
let climbProfile = PerformanceCalculator(.g2Plus, useRegressionModel: true).climbProfile(
    weight: .init(value: 6000, unit: .pounds),
    through: ClimbLevel.column(
        for: windsAloft,
        conditions: conditions,
        fieldElevation: runway.elevation
    )
)

// Stage 2: Project the departure procedure onto a geographic path
let pathGenerator = ProcedurePathGenerator(
    climbProfile: climbProfile,
    plan: .init(segments: [.init(schedule: .enrouteObstacle(antiIce: false))]),
    magneticVariation: magneticVariation
)
guard let path = pathGenerator.departurePath(
    from: departure.legs,
    takeoffPoint: runwayEnd,
    takeoffPointAltitudeFt: fieldElevation
) else { return }

// Stage 3: Enrich with terrain and obstacle data
let generator = ProcedureTerrainPathGenerator(modelContainer: container)
let terrainPath = await generator.generate(from: path)

// Use the result
for point in terrainPath.points {
    let clearance = point.terrainElevationFt.map {
        point.aircraftAltitudeFt - $0
    }
    // Display terrain clearance profile...
}
```

## See Also

- ``PerformanceCalculator``
- ``ClimbProfile``
- ``ProcedurePathGenerator``
- ``ProcedurePath``
- ``ProcedureTerrainPathGenerator``
- ``ProcedureTerrainPath``
- ``ObstacleSurveyRegion``
- ``Obstacle-class``
- <doc:DigitalElevationModel>
