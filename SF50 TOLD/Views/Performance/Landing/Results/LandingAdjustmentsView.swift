import SF50_Shared
import SwiftUI

struct LandingAdjustmentsView: View {
  @Environment(LandingPerformanceViewModel.self)
  private var performance

  var body: some View {
    List {
      if let report = performance.landingReport, let request = performance.request(.landing) {
        BreakdownSection(
          title: String(localized: "Ground Run"),
          distance: report.results.landingRun,
          request: request,
          maximum: performance.availableLandingDistance
        )
        BreakdownSection(
          title: String(localized: "Total Distance"),
          distance: report.results.landingDistance,
          request: request,
          maximum: performance.availableLandingDistance
        )
      }
      if !performance.notes.isEmpty {
        NotesSection(notes: performance.notes)
      }
    }
    .navigationTitle("Landing Adjustments")
  }
}

#Preview {
  PreviewView(insert: .KSQL) { helper in
    let runway = try helper.load(airportID: "SQL", runway: "30")!
    helper.setLanding(runway: runway)

    return NavigationStack {
      LandingAdjustmentsView()
    }
    .environment(LandingPerformanceViewModel(container: helper.container))
  }
}

#Preview("Strong Winds") {
  PreviewView(insert: .KSQL) { helper in
    let runway = try helper.load(airportID: "SQL", runway: "30")!
    helper.setLanding(runway: runway)
    let performance = LandingPerformanceViewModel(container: helper.container)
    performance.conditions = helper.strongWinds

    return NavigationStack {
      LandingAdjustmentsView()
    }
    .environment(performance)
  }
}
