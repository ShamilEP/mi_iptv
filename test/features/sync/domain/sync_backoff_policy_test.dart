import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/features/sync/domain/services/sync_backoff_policy.dart';

void main() {
  test('SyncBackoffPolicy doubles until max', () {
    const policy = SyncBackoffPolicy(
      initial: Duration(seconds: 1),
      max: Duration(seconds: 8),
    );
    expect(policy.delayFor(0), Duration.zero);
    expect(policy.delayFor(1), const Duration(seconds: 1));
    expect(policy.delayFor(2), const Duration(seconds: 2));
    expect(policy.delayFor(3), const Duration(seconds: 4));
    expect(policy.delayFor(4), const Duration(seconds: 8));
    expect(policy.delayFor(5), const Duration(seconds: 8));
  });
}
