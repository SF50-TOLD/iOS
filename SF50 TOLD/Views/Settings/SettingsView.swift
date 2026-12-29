import Defaults
import MeasurementKitUI
import SF50_Shared
import SwiftUI

struct SettingsView: View {
  private static let defaultSafetyFactorDry = 1.67
  private static let defaultSafetyFactorContaminated = 1.92

  @Default(.sf50Generation)
  private var sf50Generation

  @Default(.updatedThrustSchedule)
  private var updatedThrustSchedule

  @Default(.emptyWeight)
  private var emptyWeight

  @Default(.fuelDensity)
  private var fuelDensity

  @Default(.safetyFactorDry)
  private var safetyFactorDry

  @Default(.safetyFactorContaminated)
  private var safetyFactorContaminated

  @Default(.useAirportLocalTime)
  private var useAirportLocalTime

  @Default(.allowsBackgroundMeteredDownloads)
  private var allowsBackgroundMeteredDownloads

  @Default(.weightUnit)
  private var weightUnit

  @Default(.fuelDensityUnit)
  private var fuelDensityUnit

  private var hasDefaultFactors: Bool {
    safetyFactorDry == Self.defaultSafetyFactorDry
      && safetyFactorContaminated == Self.defaultSafetyFactorContaminated
  }

  var body: some View {
    NavigationStack {
      Form {
        Section("Aircraft") {
          Picker("Aircraft Model", selection: sf50GenerationBinding) {
            Text("G1").tag(SF50Generation.g1)
            Text("G2").tag(SF50Generation.g2)
            Text("G2+").tag(SF50Generation.g2Plus)
            Text("G3").tag(SF50Generation.g3)
          }
          .accessibilityIdentifier("aircraftTypePicker")

          if sf50Generation == .g2 {
            VStack(alignment: .leading) {
              Toggle("Use Updated Thrust Schedule", isOn: $updatedThrustSchedule)
                .accessibilityIdentifier("updatedThrustScheduleToggle")
              Text(
                "Turn this setting on if your Vision Jet has SB5X-72-01 completed (G2+ equivalent)."
              )
              .font(.footnote)
              .fixedSize(horizontal: false, vertical: true)
            }
          }

          LabeledContent("Empty Weight") {
            MeasurementField(
              "Weight",
              value: $emptyWeight,
              in: weightUnit,
              format: .weight,
              minimum: .init(value: 0, unit: weightUnit)
            )
            .accessibilityIdentifier("weightField")
          }
          LabeledContent("Fuel Density") {
            MeasurementField(
              "Density",
              value: $fuelDensity,
              in: fuelDensityUnit,
              format: .fuelDensity,
              minimum: .init(value: 0, unit: fuelDensityUnit)
            )
            .accessibilityIdentifier("fuelDensityField")
          }
        }

        Section("Performance") {
          ModelToggleView()
        }

        Section {
          LabeledContent("Dry") {
            NumericField(
              "Factor",
              value: $safetyFactorDry,
              format: .number.precision(.fractionLength(0...2)),
              minimum: 1.0
            )
            .accessibilityIdentifier("safetyFactorDryField")
          }
          LabeledContent("Contaminated") {
            NumericField(
              "Factor",
              value: $safetyFactorContaminated,
              format: .number.precision(.fractionLength(0...2)),
              minimum: 1.0
            )
            .accessibilityIdentifier("safetyFactorContaminatedField")
          }

          Button("Use AFM Safety Factors") {
            safetyFactorDry = Self.defaultSafetyFactorDry
            safetyFactorContaminated = Self.defaultSafetyFactorContaminated
          }
          .disabled(hasDefaultFactors)
          .accessibilityIdentifier("useDefaultFactorsButton")
        } header: {
          Text("Safety Factors")
        } footer: {
          Text(
            "A wet runway takes the dry factor for landing, on top of the AFM’s 15% wet-runway increase. The contaminated factor applies to standing water, slush, and snow, and to takeoffs from any runway that isn’t dry, because the AFM has only dry takeoff data. If it’s less than the dry factor, the dry factor is used."
          )
        }

        Section {
          NavigationLink("Takeoff/Landing Scenarios…", destination: ScenariosSettingsView())
            .accessibilityIdentifier("scenariosNavigationLink")
        }

        Section("Display") {
          NavigationLink("Units…", destination: UnitsSettingsView())
            .accessibilityIdentifier("unitsNavigationLink")
          Picker("Time Zone Display", selection: $useAirportLocalTime) {
            Text("UTC").tag(false)
            Text("Airport Local").tag(true)
          }
          .accessibilityIdentifier("timeZoneDisplayPicker")
        }

        Section {
          NavigationLink("Terrain Data…", destination: TerrainSettingsView())
            .accessibilityIdentifier("terrainNavigationLink")
          Toggle(
            "Allow Background Downloads on Metered Networks",
            isOn: $allowsBackgroundMeteredDownloads
          )
          .accessibilityIdentifier("allowsBackgroundMeteredDownloadsToggle")
        } header: {
          Text("Data")
        } footer: {
          Text(
            "When the airport data expires, it is replaced in the background while the device is charging. Without this, that waits for Wi-Fi, or for 5G set to Allow More Data, and skips Low Data Mode."
          )
        }
      }.navigationTitle("Settings")
    }
  }

  private var sf50GenerationBinding: Binding<SF50Generation> {
    Binding(
      get: { sf50Generation ?? .g2 },
      set: { newValue in
        sf50Generation = newValue
        switch newValue {
          case .g1: updatedThrustSchedule = false
          case .g2: break  // Keep current updatedThrustSchedule setting
          case .g2Plus, .g3: updatedThrustSchedule = true
        }
      }
    )
  }
}

#Preview {
  SettingsView()
}
