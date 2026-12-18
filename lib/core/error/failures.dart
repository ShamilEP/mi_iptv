/// Domain-level failure hierarchy. Map transport/plugin errors in adapters.
sealed class Failure {
  const Failure(this.message);
  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Network unavailable']);
}

final class AuthFailure extends Failure {
  const AuthFailure([
    super.message = 'Authentication failed',
    this.kind = AuthFailureKind.unknown,
  ]);

  /// Coarse taxonomy for TV-021 register / login UI branching.
  final AuthFailureKind kind;
}

enum AuthFailureKind {
  unknown,
  validation,
  emailConflict,
  invalidCredentials,
  rateLimited,
  network,
}

final class SyncFailure extends Failure {
  const SyncFailure([super.message = 'Sync failed']);
}

final class PlaybackFailure extends Failure {
  const PlaybackFailure([
    super.message = 'Playback failed',
    this.kind = PlaybackFailureKind.unknown,
  ]);

  /// Coarse taxonomy aligned with TV-054 player errors.
  final PlaybackFailureKind kind;
}

enum PlaybackFailureKind { network, source, decoder, unknown }

final class SourceFailure extends Failure {
  const SourceFailure([
    super.message = 'Source operation failed',
    this.kind = SourceFailureKind.unknown,
  ]);

  /// Coarse taxonomy for TV-024 source setup UI branching.
  final SourceFailureKind kind;
}

enum SourceFailureKind {
  unknown,
  validation,
  network,
}

final class ProfileFailure extends Failure {
  const ProfileFailure([
    super.message = 'Profile operation failed',
    this.kind = ProfileFailureKind.unknown,
  ]);

  /// Coarse taxonomy for TV-023 onboarding preferences.
  final ProfileFailureKind kind;
}

enum ProfileFailureKind {
  unknown,
  validation,
  network,
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure([super.message = 'Unexpected error']);
}
