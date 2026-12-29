public import Defaults

/// A production generation of the SF50 Vision Jet, as the pilot chooses it in Settings.
///
/// The raw values are what the setting is stored as.
public enum SF50Generation: String, CaseIterable, Sendable, Defaults.Serializable {
  /// The first generation.
  case g1 = "G1"
  /// The second generation, which may have had its thrust schedule updated.
  case g2 = "G2"
  /// The second generation built with the updated thrust schedule.
  case g2Plus = "G2+"
  /// The third generation.
  case g3 = "G3"
}
