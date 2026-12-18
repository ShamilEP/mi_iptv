/// Showcase catalog entry for Companion Explore (DSN-052 / CMP-042).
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
  });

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
    );
  }
}

/// Showcase row kinds on Explore.
enum CompanionExploreKind { featured, live, movies, favorites }
