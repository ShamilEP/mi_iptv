import '../../../../core/network/api_exception.dart';
import '../../../../core/network/authenticating_api_client.dart';
import '../../../../core/network/openapi/mi_iptv_api_client.dart';
import '../../domain/entities/sync_conflict_notice.dart';
import '../../domain/entities/sync_push_result.dart';
import '../../domain/repositories/sync_remote_gateway.dart';

/// OpenAPI-backed [SyncRemoteGateway] (TV-009 / BE-061 / BE-062 / BE-067).
final class ApiSyncRemoteGateway implements SyncRemoteGateway {
  ApiSyncRemoteGateway(this._api);

  final MiIptvApiClient _api;

  @override
  Future<List<SyncPushEventResult>> pushBatchedEvents(
    List<Map<String, Object?>> events,
  ) async {
    if (events.isEmpty) return const [];
    final response = await _api.acceptBatchedSyncEvents(
      body: <String, Object?>{'events': events},
    );
    if (!response.isSuccess) {
      throw apiExceptionFromResponse(response);
    }
    final json = _asObject(response.body);
    final rawResults = json['results'];
    if (rawResults is! List) {
      throw const ApiException(
        message: 'Expected sync events.results array',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    return rawResults
        .map(_parsePushResult)
        .whereType<SyncPushEventResult>()
        .toList(growable: false);
  }

  @override
  Future<SyncDeltaPage> pullState({
    required int cursor,
    int limit = 500,
  }) async {
    final response = await _api.getSyncState(cursor: cursor, limit: limit);
    if (response.statusCode == 409) {
      final body = _asObject(response.body);
      final floor = body['tombstoneFloor'];
      throw SyncFullResyncRequiredException(
        tombstoneFloor: floor is int ? floor : int.tryParse('$floor') ?? 0,
        message: body['message'] is String ? body['message'] as String : null,
      );
    }
    if (!response.isSuccess) {
      throw apiExceptionFromResponse(response);
    }
    final json = _asObject(response.body);
    final rawChanges = json['changes'];
    if (rawChanges is! List) {
      throw const ApiException(
        message: 'Expected sync state.changes array',
        statusCode: 200,
        code: 'CLIENT_INVALID_BODY',
      );
    }
    final changes = <SyncDeltaChange>[];
    for (final item in rawChanges) {
      final change = _parseDelta(item);
      if (change != null) changes.add(change);
    }
    return SyncDeltaPage(
      changes: changes,
      nextCursor: _asInt(json['nextCursor']) ?? cursor,
      serverTimestamp: _asDateTime(json['serverTimestamp']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      truncated: json['truncated'] == true,
    );
  }

  SyncPushEventResult? _parsePushResult(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.map((key, value) => MapEntry('$key', value));
    final clientEventId = map['clientEventId'];
    final entity = map['entity'];
    final serverTimestamp = _asDateTime(map['serverTimestamp']);
    final currentVersion = _asInt(map['currentVersion']);
    final resolvedBy = map['resolvedBy'];
    if (clientEventId is! String ||
        entity is! String ||
        serverTimestamp == null ||
        currentVersion == null ||
        resolvedBy is! String) {
      return null;
    }
    return SyncPushEventResult(
      entity: entity,
      clientEventId: clientEventId,
      accepted: map['accepted'] == true,
      currentVersion: currentVersion,
      serverTimestamp: serverTimestamp,
      resolvedBy: resolvedBy,
      changeSeq: _asInt(map['changeSeq']),
      conflict: _parseConflict(map['conflict'], fallbackEntity: entity),
    );
  }

  SyncDeltaChange? _parseDelta(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.map((key, value) => MapEntry('$key', value));
    final entity = map['entity'];
    final seq = _asInt(map['seq']);
    final payloadRaw = map['payload'];
    if (entity is! String || seq == null || payloadRaw is! Map) return null;
    return SyncDeltaChange(
      entity: entity,
      seq: seq,
      deleted: map['deleted'] == true,
      payload: payloadRaw.map((key, value) => MapEntry('$key', value)),
    );
  }

  SyncConflictNotice? _parseConflict(
    Object? raw, {
    required String fallbackEntity,
  }) {
    if (raw is! Map) return null;
    final map = raw.map((key, value) => MapEntry('$key', value));
    final entity =
        map['entity'] is String ? map['entity'] as String : fallbackEntity;
    final operation = map['operation'];
    final resolvedBy = map['resolvedBy'];
    if (operation is! String || resolvedBy is! String) return null;
    return SyncConflictNotice(
      entity: entity,
      operation: operation,
      resolvedBy: resolvedBy,
    );
  }

  Map<String, Object?> _asObject(Object? body) {
    if (body is Map<String, Object?>) return body;
    if (body is Map) {
      return body.map((key, value) => MapEntry('$key', value));
    }
    throw const ApiException(
      message: 'Expected JSON object body',
      statusCode: 200,
      code: 'CLIENT_INVALID_BODY',
    );
  }

  int? _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }

  DateTime? _asDateTime(Object? value) {
    if (value is! String || value.isEmpty) return null;
    return DateTime.tryParse(value)?.toUtc();
  }
}
