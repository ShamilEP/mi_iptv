import 'dart:math';

/// Generates OpenAPI-shaped uuid strings without a third-party package (TV-009).
abstract interface class ClientEventIdGenerator {
  String next();
}

/// Random UUID v4-style ids (stable across outbox retries via [SyncOutboxEntry.id]).
final class RandomClientEventIdGenerator implements ClientEventIdGenerator {
  RandomClientEventIdGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  @override
  String next() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}
