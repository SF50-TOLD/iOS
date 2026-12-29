import MeasurementKit
import SF50_Shared
import SwiftUI

/// The terrain profile chart, its weather layer controls, and the credits they owe.
///
/// Shared by the climb and go-around profile screens, which plot the same chart from the same
/// pipeline and differ only in what they say when there is nothing to plot yet.
struct TerrainProfileSection: View {

  // MARK: - Inputs

  /// The computed path, or `nil` while there is nothing to draw.
  let terrainPath: ProcedureTerrainPath?

  /// The climb profile the path was flown on, which the wind barbs are read from.
  let climbProfile: ClimbProfile?

  /// The climb chart the path finishes its climb on, whose uncovered altitudes are marked.
  let finalSegmentSchedule: ClimbSchedule?

  /// Whether the regression model climbed part of the path on figures beyond the climb charts.
  let isExtrapolated: Bool

  /// Whether a winds aloft forecast covers this flight.
  ///
  /// Taken from the forecast itself rather than inferred from the profile's winds: without one
  /// `ClimbLevel.column` synthesizes a calm one, and a chart full of calm circles would
  /// read as a report of still air rather than as the absence of a report.
  let hasWindsAloft: Bool

  /// The elevation of the departure or arrival airport.
  let fieldElevation: Measurement<UnitLength>

  /// The time the weather is wanted for.
  let time: Date

  /// Whether the path is still being computed.
  let isComputing: Bool

  /// Why the path could not be computed, or nil where it was computed.
  let pathFailure: PathFailure?

  /// What to say before anything has been selected to plot.
  let noDataDescription: LocalizedStringKey

  @Environment(\.pathAtmosphereLoader)
  private var atmosphereLoader

  @State private var weatherLayer: WeatherProfileLayer
  @State private var showsWindBarbs: Bool
  @State private var atmosphereState = AtmosphereState.notLoaded

  private var atmosphere: PathAtmosphere? { atmosphereState.atmosphere }

  private var providers: WeatherProviders {
    weatherLayer.needsAtmosphere ? (atmosphere?.providers ?? []) : []
  }

  /// Whether the field layers have anything to draw.
  ///
  /// The fields are model data that has to be fetched; terrain, obstacles, and the winds aloft the
  /// path was flown on are already in hand. Planning a go-around in the air means the first are
  /// gone and the rest are not, so the picker offers only what it can actually show.
  private var fieldLayersAvailable: Bool {
    if let atmosphere { return !atmosphere.isEmpty }
    // Not yet attempted or still loading: keep them selectable rather than flickering disabled.
    return !atmosphereState.hasFailed
  }

  var body: some View {
    Section {
      if isComputing {
        ComputingRow()
      } else if let terrainPath {
        ProfileChart(
          terrainPath: terrainPath,
          fieldElevation: fieldElevation,
          atmosphere: atmosphere,
          climbProfile: climbProfile,
          finalSegmentSchedule: finalSegmentSchedule,
          weatherLayer: $weatherLayer,
          showsWindBarbs: $showsWindBarbs,
          fieldLayersAvailable: fieldLayersAvailable,
          hasWindsAloft: hasWindsAloft,
          providers: providers
        )
      } else if let pathFailure {
        ContentUnavailableView(
          pathFailure.title,
          systemImage: "mountain.2",
          description: pathFailure.message
        )
      } else {
        ContentUnavailableView(
          "No Data",
          systemImage: "mountain.2",
          description: Text(noDataDescription)
        )
      }
    } header: {
      Text("Terrain Profile")
    } footer: {
      ProfileFooter(
        hasPath: terrainPath != nil,
        hasWindsAloft: hasWindsAloft,
        atmosphereState: atmosphereState,
        weatherLayer: weatherLayer,
        temperatureRange: temperatureRange,
        showsFreezingLevel: showsFreezingLevel,
        showsOutsideCharts: showsOutsideCharts,
        substitutedWeight: substitutedWeight,
        isExtrapolated: isExtrapolated
      )
    }
    .task(id: weatherRequest) { await loadAtmosphere() }
    .onChange(of: fieldLayersAvailable) { _, available in
      if !available { weatherLayer = .none }
    }
    // A forecast that stops covering this flight leaves the barbs nothing to read, and the
    // synthesized calm column behind them would draw as a report of still air.
    .onChange(of: hasWindsAloft, initial: true) { _, available in
      if !available { showsWindBarbs = false }
    }
  }

  // MARK: - Computed Properties

  /// Whether the chart stripes any band the climb charts do not cover, and so wants a key for it.
  private var showsOutsideCharts: Bool {
    guard let terrainPath else { return false }
    return !TerrainProfileChartView.outsideChartsBands(
      of: terrainPath,
      fieldElevation: fieldElevation,
      climbProfile: climbProfile,
      finalSegmentSchedule: finalSegmentSchedule
    ).isEmpty
  }

  /// The charted weight whose climb figures the path was flown on in place of a lighter aircraft's.
  private var substitutedWeight: Measurement<UnitMass>? {
    guard let climbProfile, let finalSegmentSchedule else { return nil }
    return climbProfile.substitutedWeight(for: finalSegmentSchedule)
  }

  private var temperatureRange: ClosedRange<Measurement<UnitTemperature>>? {
    guard weatherLayer == .temperature, let terrainPath, let atmosphere else { return nil }
    return atmosphere.temperatureRange(
      from: fieldElevation,
      to: visibleCeiling(of: terrainPath)
    )
  }

  /// Whether the chart is actually ruling a freezing level, and so wants a key for it.
  ///
  /// Asked of the same sampling the chart draws from, so the key can't appear for a line that
  /// falls outside the visible band.
  private var showsFreezingLevel: Bool {
    guard weatherLayer == .temperature || weatherLayer == .icing,
      let terrainPath,
      let atmosphere
    else { return false }

    return !atmosphere.freezingLevel(
      toDistanceNM: terrainPath.totalDistanceNM,
      between: fieldElevation,
      and: visibleCeiling(of: terrainPath)
    ).isEmpty
  }

  /// What the atmosphere is loaded for; a change reloads it.
  ///
  /// Deliberately not conditioned on a field layer being chosen. Whether the layers can be served
  /// has to be known before the picker is opened, or it cannot disable what it cannot show — and
  /// the fetch is small, cached, and shared with whichever layer is picked next.
  private var weatherRequest: WeatherRequest? {
    guard let terrainPath, !terrainPath.points.isEmpty else { return nil }
    return .init(
      points: terrainPath.points.map {
        .init(coordinate: $0.coordinate, distanceNM: $0.distanceNM)
      },
      time: time
    )
  }

  // MARK: - Initialization

  /// Creates the section.
  ///
  /// The two weather selections are inputs only so a preview can open on one; the chart owns them
  /// from then on. In the app both take their defaults and the section opens showing neither.
  init(
    terrainPath: ProcedureTerrainPath?,
    climbProfile: ClimbProfile?,
    finalSegmentSchedule: ClimbSchedule?,
    isExtrapolated: Bool,
    hasWindsAloft: Bool,
    fieldElevation: Measurement<UnitLength>,
    time: Date,
    isComputing: Bool,
    pathFailure: PathFailure?,
    noDataDescription: LocalizedStringKey,
    initialWeatherLayer: WeatherProfileLayer = .none,
    initialShowsWindBarbs: Bool = false
  ) {
    self.terrainPath = terrainPath
    self.climbProfile = climbProfile
    self.finalSegmentSchedule = finalSegmentSchedule
    self.isExtrapolated = isExtrapolated
    self.hasWindsAloft = hasWindsAloft
    self.fieldElevation = fieldElevation
    self.time = time
    self.isComputing = isComputing
    self.pathFailure = pathFailure
    self.noDataDescription = noDataDescription
    _weatherLayer = .init(initialValue: initialWeatherLayer)
    _showsWindBarbs = .init(initialValue: initialShowsWindBarbs)
  }

  // MARK: - Loading

  private func visibleCeiling(of terrainPath: ProcedureTerrainPath) -> Measurement<UnitLength> {
    TerrainProfileChartView.ceiling(
      of: terrainPath,
      fieldElevation: fieldElevation,
      climbProfile: climbProfile,
      finalSegmentSchedule: finalSegmentSchedule
    )
  }

  private func loadAtmosphere() async {
    guard let weatherRequest else {
      atmosphereState = .notLoaded
      return
    }

    atmosphereState = .loading
    do {
      atmosphereState = .loaded(
        try await atmosphereLoader.atmosphere(
          along: weatherRequest.points,
          at: weatherRequest.time
        )
      )
    } catch {
      guard !Task.isCancelled else { return }
      atmosphereState = .failed(.init(error))
    }
  }

  // MARK: - Subtypes

  private struct WeatherRequest: Equatable {
    let points: [PathAtmosphereLoader.PathPoint]
    let time: Date
  }
}

/// How far the atmosphere behind the field layers has got.
private enum AtmosphereState {
  case notLoaded
  case loading
  case loaded(PathAtmosphere)
  case failed(PathAtmosphereLoader.Failure)

  /// What was loaded, if the load has finished and succeeded.
  var atmosphere: PathAtmosphere? {
    guard case .loaded(let atmosphere) = self else { return nil }
    return atmosphere
  }

  var isLoading: Bool {
    if case .loading = self { return true }
    return false
  }

  var hasFailed: Bool {
    if case .failed = self { return true }
    return false
  }
}

/// The spinner shown while the path is still being computed.
private struct ComputingRow: View {
  var body: some View {
    HStack {
      Spacer()
      TerrainComputingIndicator()
      Spacer()
    }
    .padding()
  }
}

/// The chart itself, with the weather controls and the credits inside its box.
private struct ProfileChart: View {

  // MARK: - Constants

  private static let heightPts: CGFloat = 300

  /// How much room above the chart the weather controls sit in: their own height and no more, so
  /// the chart's axis label supplies the gap below them.
  private static let controlsHeadroomPts: CGFloat = 26

  // MARK: - Inputs

  let terrainPath: ProcedureTerrainPath
  let fieldElevation: Measurement<UnitLength>
  let atmosphere: PathAtmosphere?
  let climbProfile: ClimbProfile?
  let finalSegmentSchedule: ClimbSchedule?

  @Binding var weatherLayer: WeatherProfileLayer
  @Binding var showsWindBarbs: Bool

  let fieldLayersAvailable: Bool
  let hasWindsAloft: Bool
  let providers: WeatherProviders

  var body: some View {
    TerrainProfileChartView(
      terrainPath: terrainPath,
      fieldElevation: fieldElevation,
      atmosphere: atmosphere,
      climbProfile: climbProfile,
      finalSegmentSchedule: finalSegmentSchedule,
      weatherLayer: weatherLayer,
      showsWindBarbs: showsWindBarbs
    )
    .frame(height: Self.heightPts)
    // Headroom for the controls, so the chart's top gridline clears them rather than running right
    // under the pills.
    .padding(.top, Self.controlsHeadroomPts)
    .overlay(alignment: .topLeading) {
      ProfileWeatherControls(
        layer: $weatherLayer,
        showsWindBarbs: $showsWindBarbs,
        fieldLayersAvailable: fieldLayersAvailable,
        hasWindsAloft: hasWindsAloft
      )
    }
    // The credit is owed by the layer drawn here, and the corner below the axis is the only part of
    // the chart's box nothing else occupies.
    .overlay(alignment: .bottomTrailing) {
      WeatherCredits(providers: providers)
    }
  }
}

/// What the section says below the chart: the key to the layer showing, and what the chart can't
/// draw.
///
/// A field layer that can't be served is left to the weather pill, which goes dead when there is no
/// atmosphere behind it. Saying it here as well would explain in prose what the control already
/// shows.
private struct ProfileFooter: View {

  let hasPath: Bool
  let hasWindsAloft: Bool
  let atmosphereState: AtmosphereState
  let weatherLayer: WeatherProfileLayer
  let temperatureRange: ClosedRange<Measurement<UnitTemperature>>?
  let showsFreezingLevel: Bool
  let showsOutsideCharts: Bool
  let substitutedWeight: Measurement<UnitMass>?
  let isExtrapolated: Bool

  private var atmosphere: PathAtmosphere? { atmosphereState.atmosphere }

  private var showsLegend: Bool {
    weatherLayer.needsAtmosphere && atmosphere?.isEmpty == false
  }

  private var isTruncated: Bool {
    atmosphere?.isTruncated == true && weatherLayer.needsAtmosphere
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      if hasPath, let substitutedWeight {
        Text(
          "Plotted with climb figures for \(substitutedWeight.asWeight, format: .weight), the lightest weight in the AFM’s climb charts.",
          comment: "The weight is the lightest the climb charts cover, e.g. “4,500 lb”."
        )
      }
      if hasPath && isExtrapolated {
        Text(
          "Part of this climb is outside the AFM’s climb charts. It is plotted with estimates from the regression model."
        )
      }
      if hasPath && !hasWindsAloft {
        Text("No winds aloft forecast covers this time, so there are no wind barbs to draw.")
      }
      if hasPath && atmosphereState.isLoading {
        Text("Loading weather layers…")
      }
      if isTruncated {
        Text("The path runs beyond the weather sampled for it; the layer stops short of its end.")
      }
      if showsLegend {
        WeatherLayerLegend(
          layer: weatherLayer,
          temperatureRange: temperatureRange,
          showsFreezingLevel: showsFreezingLevel
        )
      }
      if showsOutsideCharts {
        OutsideChartsKey()
      }
    }
  }
}

// periphery:ignore - consumed only by the #Preview macros below
private struct SectionPreview: View {
  var outcome: PreviewPathAtmosphereLoader.Outcome = .loaded(.previewMultiColumn)
  var hasWindsAloft = true
  var layer = WeatherProfileLayer.none
  var showsWindBarbs = false
  var pathFailure: PathFailure?
  var terrainPath = ProcedureTerrainPath.preview
  var climbProfile = ClimbProfile.preview

  var body: some View {
    List {
      TerrainProfileSection(
        terrainPath: pathFailure == nil ? terrainPath : nil,
        climbProfile: climbProfile,
        finalSegmentSchedule: .enrouteObstacle(antiIce: false),
        isExtrapolated: false,
        hasWindsAloft: hasWindsAloft,
        fieldElevation: .zero,
        time: .now,
        isComputing: false,
        pathFailure: pathFailure,
        noDataDescription: "Select a departure procedure to view terrain profile.",
        initialWeatherLayer: layer,
        initialShowsWindBarbs: showsWindBarbs
      )
    }
    .environment(\.pathAtmosphereLoader, PreviewPathAtmosphereLoader(outcome))
  }
}

#Preview("Weather layers", arguments: WeatherProfileLayer.allCases) { layer in
  SectionPreview(layer: layer)
}

#Preview("Wind barbs") {
  SectionPreview(showsWindBarbs: true)
}

/// The go-around case: in the air with no connection. The weather layers can't be fetched and are
/// offered as disabled, but terrain, obstacles, and the winds aloft still plot.
///
/// Stands for every reason the layers can be missing. `.offline` and `.unavailable` are distinct
/// failures, but `fieldLayersAvailable` reads only `atmosphereState.hasFailed`, so the section
/// draws them identically — a second preview for the other case showed the same picture.
#Preview("Weather layers unavailable") {
  SectionPreview(outcome: .offline, showsWindBarbs: true)
}

/// No forecast reached this flight, so there is nothing for the barbs to draw.
#Preview("No winds aloft") {
  SectionPreview(outcome: .offline, hasWindsAloft: false)
}

/// The service answered, but no column over this path reported a usable level. Nothing says so but
/// the dead weather pill.
#Preview("Nothing reported") {
  SectionPreview(outcome: .loaded(.init(columns: [], providers: [])))
}

// MARK: - Failure states

#Preview(
  "Path failures",
  arguments: [
    PreviewVariant<PathFailure>(
      "Ran off the charts",
      .outsideCharts(altitude: .init(value: 24000, unit: .feet))
    ),
    PreviewVariant("Too heavy", .tooHeavy(heaviestCharted: .init(value: 6000, unit: .pounds))),
    PreviewVariant("Gap in the charts", .chartGap(altitude: .init(value: 12500, unit: .feet))),
    PreviewVariant("Procedure could not be plotted", .procedure)
  ]
) { variant in
  SectionPreview(pathFailure: variant.value)
}

/// The aircraft is lighter than the charts cover, so the tabular model's path is flown on the
/// lightest charted weight's figures, and the footer says so.
#Preview("Lighter than the charts") {
  SectionPreview(climbProfile: .previewLighterThanCharts)
}

/// The climb ran off the charts partway along the procedure, so the path is drawn as far as they go
/// and the altitudes above are striped.
#Preview("Outside published AFM data") {
  SectionPreview(terrainPath: .previewEndsAtChartEdge, climbProfile: .previewChartsEndAt4000Ft)
}
