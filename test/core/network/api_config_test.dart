import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_config.dart';

void main() {
  group('ApiConfig (TV-006)', () {
    test('defaults to sensible connect and receive timeouts', () {
      final config = ApiConfig(baseUrl: Uri.parse('https://api.example.com'));

      expect(config.connectTimeout, ApiConfig.defaultConnectTimeout);
      expect(config.receiveTimeout, ApiConfig.defaultReceiveTimeout);
      expect(ApiConfig.defaultConnectTimeout, const Duration(seconds: 10));
      expect(ApiConfig.defaultReceiveTimeout, const Duration(seconds: 30));
    });

    test('rejects non-HTTPS base URLs', () {
      expect(
        () => ApiConfig(baseUrl: Uri.parse('http://api.example.com')),
        throwsArgumentError,
      );
    });

    test('resolve uses dart-define override when HTTPS', () {
      final config = ApiConfig.resolve(
        fallback: Uri.parse('https://fallback.example.com'),
        dartDefine: 'https://override.example.com/v1',
      );

      expect(config.baseUrl.host, 'override.example.com');
      expect(config.baseUrl.scheme, 'https');
    });

    test('resolve keeps fallback when dart-define is empty', () {
      final config = ApiConfig.resolve(
        fallback: Uri.parse('https://fallback.example.com'),
        dartDefine: '  ',
      );

      expect(config.baseUrl.host, 'fallback.example.com');
    });
  });
}
