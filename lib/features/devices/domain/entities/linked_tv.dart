/// A TV linked to the signed-in account (CMP-022 / FR-035).
final class LinkedTv {
  const LinkedTv({
    required this.id,
    required this.name,
    required this.online,
    required this.isActive,
  });

  final String id;

  /// Server display name (nullable on wire → empty falls back to id short form).
  final String name;

  /// Live presence from BE-076 (`connectionStatus`: online | offline).
  final bool online;

  /// Client-only preference: target TV for remote / send-to-TV.
  final bool isActive;

  LinkedTv copyWith({
    String? id,
    String? name,
    bool? online,
    bool? isActive,
  }) {
    return LinkedTv(
      id: id ?? this.id,
      name: name ?? this.name,
      online: online ?? this.online,
      isActive: isActive ?? this.isActive,
    );
  }
}
