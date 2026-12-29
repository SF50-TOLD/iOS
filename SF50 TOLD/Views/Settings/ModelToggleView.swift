import Defaults
import SF50_Shared
import SwiftUI

struct ModelToggleView: View {
  @Default(.useRegressionModel)
  var useRegressionModel

  var body: some View {
    VStack(alignment: .leading) {
      Picker("Performance Model", selection: $useRegressionModel) {
        Text("Tabular").tag(false)
        Text("Regression").tag(true)
      }
      .pickerStyle(MenuPickerStyle())
      .accessibilityIdentifier("selectModelToggle")

      VStack(alignment: .leading, spacing: 8) {
        if useRegressionModel {
          HStack {
            Image(systemName: "x.circle")
              .foregroundStyle(.red)
              .accessibilityLabel("Disadvantage")
            Text(
              "Will have small deviations from book values (usually less than 100 ft). The ± beside a figure is one standard deviation, not a limit on the error."
            )
          }
          HStack {
            Image(systemName: "checkmark.circle")
              .foregroundStyle(.green)
              .accessibilityLabel("Advantage")
            Text(
              "Will provide estimates for some weights, altitudes, and temperatures the AFM doesn’t publish, and note where it does"
            )
          }
        } else {
          HStack {
            Image(systemName: "checkmark.circle")
              .foregroundStyle(.green)
              .accessibilityLabel("Advantage")
            Text("Will match book values exactly")
          }
          HStack {
            Image(systemName: "x.circle")
              .foregroundStyle(.red)
              .accessibilityLabel("Disadvantage")
            Text(
              "Will not extrapolate: You will see “Offscale” errors when above or below published AFM weights, altitudes, and temperatures"
            )
          }
        }
      }.font(.footnote)
    }
  }
}

#Preview {
  Form {
    ModelToggleView()
  }
}
