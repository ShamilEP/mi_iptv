import 'source_public.dart';
import 'source_test_reason.dart';

/// Result of `POST /sources/{id}/test` (TV-024 / BE-043).
final class SourceTestResult {
  const SourceTestResult({
    required this.ok,
    required this.reason,
    required this.message,
    required this.source,
  });

  final bool ok;
  final SourceTestReason reason;
  final String message;
  final SourcePublic source;
}
