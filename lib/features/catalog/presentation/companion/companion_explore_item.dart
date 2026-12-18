/// Showcase catalog entry for Companion Explore (DSN-052 / CMP-042 / CMP-043).
class CompanionExploreItem {
  const CompanionExploreItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.kind,
    this.synopsis,
    this.metadata = const <String>[],
    this.durationLabel,
    this.isFavorite = false,
    this.sourceId = demoProprietarySourceId,
  });

  /// Stable demo proprietary source UUID for showcase rails (OpenAPI uuid).
  static const String demoProprietarySourceId =
      '00000000-0000-4000-8000-000000000001';

  final String id;
  final String title;
  final String subtitle;
  final CompanionExploreKind kind;

  /// Optional long description for title detail (BE-051 / CMP-042).
  final String? synopsis;

  /// Short metadata chips (year, rating, genres, type, …).
  final List<String> metadata;

  /// Human-readable duration when the catalog provides it.
  final String? durationLabel;

  final bool isFavorite;

  /// Catalog source id required by send-to-TV (BE-080).
  final String sourceId;

  /// Whether the detail surface should show metadata / synopsis blocks.
  bool get hasDetailBody =>
      (synopsis != null && synopsis!.trim().isNotEmpty) ||
      metadata.isNotEmpty ||
      (durationLabel != null && durationLabel!.trim().isNotEmpty);

  CompanionExploreItem copyWith({
    String? synopsis,
    List<String>? metadata,
    String? durationLabel,
    bool? isFavorite,
    String? sourceId,
  }) {
    return CompanionExploreItem(
      id: id,
      title: title,
      subtitle: subtitle,
      kind: kind,
      synopsis: synopsis ?? this.synopsis,
      metadata: metadata ?? this.metadata,
      durationLabel: durationLabel ?? this.durationLabel,
      isFavorite: isFavorite ?? this.isFavorite,
      sourceId: sourceId ?? this.sourceId,
    );
  }
}

/// Showcase row kinds on Explore.
enum CompanionExploreKind { featured, live, movies, favorites }
