import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/network/api_config.dart';

void main() {
  group('ApiConfig', () {
    test('requires HTTPS base URL', () {
      expect(
        () => ApiConfig(baseUrl: Uri.parse('http://api.example')),
        throwsA(isA<ArgumentError>()),
      );
      final config = ApiConfig(baseUrl: Uri.parse('https://api.example/v1/'));
      expect(config.baseUrl.toString(), 'https://api.example');
    });

    test('resolve prefers dart-define override', () {
      final config = ApiConfig.resolve(
        fallback: Uri.parse('https://fallback.example'),
        dartDefine: 'https://override.example/',
      );
      expect(config.baseUrl.toString(), 'https://override.example');
    });
  });
}
