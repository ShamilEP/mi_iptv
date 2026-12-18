import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/features/profiles/domain/entities/mvp_country.dart';

void main() {
  test('TV-023 MVP country list matches Product lock', () {
    expect(
      MvpCountry.supported.map((c) => c.isoCode).toList(),
      <String>['DO', 'FR', 'ES', 'CN', 'US', 'GB', 'JP', 'BR', 'CA', 'MX'],
    );
  });

  test('tryParse accepts ISO codes case-insensitively', () {
    expect(MvpCountry.tryParse('do'), MvpCountry.do_);
    expect(MvpCountry.tryParse('US'), MvpCountry.us);
    expect(MvpCountry.tryParse('zz'), isNull);
  });
}
