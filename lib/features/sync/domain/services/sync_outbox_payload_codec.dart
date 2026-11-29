import 'dart:convert';

import '../../../catalog/domain/entities/content_item.dart';
import '../entities/favorite_entry.dart';
import '../entities/playback_progress.dart';
import '../entities/sync_outbox_entry.dart';

/// Encodes / decodes outbox [SyncOutboxEntry.payloadJson] (no secrets).
abstract final class SyncOutboxPayloadCodec {
  static String encodePlayback({
    required PlaybackProgress progress,
    required bool completed,
  }) {
    return jsonEncode(<String, Object?>{
      'contentId': progress.contentId,
      'positionSeconds': progress.position.inSeconds,
      'durationSeconds': progress.duration?.inSeconds,
      'completed': completed,
      'syncVersion': progress.sync.syncVersion,
      'forceReset': progress.forceReset,
    });
  }

  static String encodeFavorite({
    required FavoriteEntry entry,
    required SyncOutboxOperation operation,
  }) {
    return jsonEncode(<String, Object?>{
      'itemId': entry.contentId,
      'action': operation == SyncOutboxOperation.delete ? 'remove' : 'add',
      'syncVersion': entry.sync.syncVersion,
      'type': _favoriteType(entry.contentType),
      'sortOrder': entry.order,
    });
  }

  static Map<String, Object?> decodeMap(String payloadJson) {
    final decoded = jsonDecode(payloadJson);
    if (decoded is! Map) {
      throw FormatException('Outbox payload must be a JSON object');
    }
    return decoded.map((key, value) => MapEntry('$key', value));
  }

  /// Builds one batched sync event body for `POST /sync/events`.
  static Map<String, Object?> toBatchedEvent(SyncOutboxEntry entry) {
    final payload = decodeMap(entry.payloadJson);
    switch (entry.entityKind) {
      case SyncOutboxEntityKind.playbackProgress:
        return <String, Object?>{
          'entity': 'playback_state',
          'clientEventId': entry.id,
          'contentId': payload['contentId'] ?? entry.entityId,
          'position': payload['positionSeconds'] ?? 0,
          'duration': payload['durationSeconds'],
          'completed': payload['completed'] ?? false,
          'syncVersion': payload['syncVersion'] ?? 0,
          'forceReset': payload['forceReset'] ?? false,
        };
      case SyncOutboxEntityKind.favorite:
        return <String, Object?>{
          'entity': 'favorite',
          'clientEventId': entry.id,
          'itemId': payload['itemId'] ?? entry.entityId,
          'action': payload['action'] ??
              (entry.operation == SyncOutboxOperation.delete ? 'remove' : 'add'),
          'syncVersion': payload['syncVersion'] ?? 0,
          'type': payload['type'],
          'sortOrder': payload['sortOrder'],
        };
      case SyncOutboxEntityKind.setting:
      case SyncOutboxEntityKind.source:
        throw UnsupportedError(
          'Outbox entity ${entry.entityKind} is not in MVP batch push',
        );
    }
  }

  static String _favoriteType(ContentType type) {
    return type == ContentType.channel ? 'channel' : 'vod';
  }
}
