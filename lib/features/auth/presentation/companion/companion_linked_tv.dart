import '../../../devices/domain/entities/linked_tv.dart';

/// Whether a linked TV is reachable from the Companion (DSN-050).
enum CompanionTvConnection {
  /// The TV is linked and currently connected.
  connected,

  /// The TV is linked and currently offline.
  offline,
}

/// A TV linked to the signed-in account (presentation view of [LinkedTv]).
class CompanionLinkedTv {
  const CompanionLinkedTv({
    required this.id,
    required this.name,
    required this.connection,
    this.isActive = false,
  });

  /// Stable device id from the account devices API.
  final String id;

  /// Display name of the TV.
  final String name;

  /// Visible connection state for this TV.
  final CompanionTvConnection connection;

  /// Client-preferred active TV for remote / send-to-TV.
  final bool isActive;

  factory CompanionLinkedTv.fromDomain(LinkedTv tv) {
    return CompanionLinkedTv(
      id: tv.id,
      name: tv.name,
      connection: tv.online
          ? CompanionTvConnection.connected
          : CompanionTvConnection.offline,
      isActive: tv.isActive,
    );
  }

  LinkedTv toDomain() {
    return LinkedTv(
      id: id,
      name: name,
      online: connection == CompanionTvConnection.connected,
      isActive: isActive,
    );
  }
}
