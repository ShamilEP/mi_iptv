/// Narrow duplex text socket used by [IoWebSocketRealtimeClient] (CMP-033).
///
/// Keeps `dart:io` WebSocket behind an adapter so unit tests can inject fakes
/// without opening a real WSS connection.
abstract interface class RealtimeSocket {
  /// Inbound frames (JSON [String] or already-decoded maps).
  Stream<Object?> get messages;

  /// Sends a UTF-8 text frame.
  void add(String data);

  /// Closes the socket.
  Future<void> close([int? code, String? reason]);

  /// True after [close] or remote hang-up.
  bool get isClosed;
}

/// Opens an authenticated realtime socket for [uri] with [headers].
typedef RealtimeSocketConnector = Future<RealtimeSocket> Function({
  required Uri uri,
  required Map<String, String> headers,
});
