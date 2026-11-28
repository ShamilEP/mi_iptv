/// Whether a companion command can run on the Android TV client (TV-016).
enum TvRemoteFeasibility {
  /// Feasible for a normal app on TV minSdk 34 when its precondition holds.
  supported,

  /// Blocked for a normal app by permission or background-activity rules.
  unsupported,
}

/// One row of the TV-016 command list used by BE-079 and CMP-030.
final class TvRemoteCommandSpec {
  const TvRemoteCommandSpec({
    required this.wireName,
    required this.feasibility,
    required this.mechanism,
    this.precondition = '',
    this.normalPermission,
  });

  /// Stable schema token. Unique across the catalog.
  final String wireName;

  final TvRemoteFeasibility feasibility;

  /// How the TV client performs or refuses the command.
  final String mechanism;

  /// Condition beyond a running TV process. Empty when none.
  final String precondition;

  /// Install-time normal permission the later executor must declare.
  final String? normalPermission;

  bool get isSupported => feasibility == TvRemoteFeasibility.supported;
}
