import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/features/catalog/domain/entities/content_item.dart';
import 'package:mi_iptv/features/catalog/domain/entities/companion_cached_browse.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_from_cache.dart';
import 'package:mi_iptv/features/catalog/presentation/companion/companion_explore_item.dart';
import 'package:mi_iptv/features/sync/domain/entities/favorite_entry.dart';
import 'package:mi_iptv/features/sync/domain/entities/sync_metadata.dart';

void main() {
  group('CompanionExploreItem', () {
    test('copyWith toggles favorite and preserves detail fields', () {
      const item = CompanionExploreItem(
        id: 'movie-1',
        title: 'Harbor Lights',
        subtitle: 'Drama',
        kind: CompanionExploreKind.movies,
        synopsis: 'A coastal detective returns home.',
        metadata: <String>['2024', 'Movie'],
        durationLabel: '1h 48m',
      );

      final favorited = item.copyWith(isFavorite: true);

      expect(favorited.isFavorite, isTrue);
      expect(favorited.synopsis, item.synopsis);
      expect(favorited.metadata, item.metadata);
      expect(favorited.durationLabel, item.durationLabel);
      expect(item.hasDetailBody, isTrue);
    });
  });

  group('CompanionExploreFromCache', () {
    test('maps genres into metadata and marks favorites', () {
      final browse = CompanionCachedBrowse(
        channels: const <ContentItem>[],
        vod: const <ContentItem>[
          ContentItem(
            contentId: 'vod-1',
            type: ContentType.vodMovie,
            title: 'Night Run',
            genres: <String>['Action'],
          ),
        ],
        favorites: <FavoriteEntry>[
          FavoriteEntry(
            contentId: 'vod-1',
            contentType: ContentType.vodMovie,
            title: 'Night Run',
            order: 0,
            sync: SyncMetadata(
              syncVersion: 1,
              updatedAtServer: DateTime.utc(2026, 1, 1),
            ),
          ),
        ],
      );

      final movies = CompanionExploreFromCache.movies(browse);
      final favorites = CompanionExploreFromCache.favorites(browse);

      expect(movies.single.metadata, containsAll(<String>['Action', 'Movie']));
      expect(favorites.single.isFavorite, isTrue);
      expect(favorites.single.metadata, contains('Movie'));
    });
  });
}
