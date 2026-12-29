import Defaults
import SF50_Shared
import SwiftUI

/// Says which safety factor, if any, a runway condition code takes.
struct RwyCCWarningView: View {
  /// The code of a dry runway.
  private static let dryCode: UInt8 = 6

  let rwyCC: UInt8

  @Default(.safetyFactorDry)
  private var safetyFactorDry

  @Default(.safetyFactorContaminated)
  private var safetyFactorContaminated

  private var safetyFactorConfigured: Bool {
    safetyFactorDry != 1.0 || safetyFactorContaminated != 1.0
  }

  private var explanation: LocalizedStringKey {
    rwyCC == Self.dryCode
      ? "RwyCC 6 is a dry runway, and takes the dry safety factor."
      : "RwyCC landing distances include the AC 91-79B landing distance factors, so your safety factor isn’t added to them. Takeoffs take the contaminated safety factor."
  }

  var body: some View {
    if safetyFactorConfigured {
      Label(explanation, systemImage: "info.circle")
        .font(.subheadline)
        .foregroundColor(.secondary)
    }
  }
}

#Preview("Dry") {
  List {
    RwyCCWarningView(rwyCC: 6)
  }
}

#Preview("Contaminated") {
  List {
    RwyCCWarningView(rwyCC: 3)
  }
}
