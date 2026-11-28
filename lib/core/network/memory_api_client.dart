import 'api_client.dart';

/// In-memory [ApiClient] for unit tests (CMP-004).
///
/// Script responses with [enqueue] / [onSend]. Never opens sockets.
final class MemoryApiClient implements ApiClient {
  MemoryApiClient({this.onSend});

  final List<ApiRequest> requests = [];
  final List<ApiResponse> _queue = [];
  final Future<ApiResponse> Function(ApiRequest request)? onSend;

  void enqueue(ApiResponse response) => _queue.add(response);

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    requests.add(request);
    if (onSend != null) {
      return onSend!(request);
    }
    if (_queue.isEmpty) {
      return const ApiResponse(statusCode: 500, body: {'error': 'no queued response', 'code': 'TEST'});
    }
    return _queue.removeAt(0);
  }
}
