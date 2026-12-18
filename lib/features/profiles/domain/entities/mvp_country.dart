/// MVP onboarding country list (FR-002 / US-09) — Product-locked 2026-12-18.
enum MvpCountry {
  do_,
  fr,
  es,
  cn,
  us,
  gb,
  jp,
  br,
  ca,
  mx;

  /// ISO 3166-1 alpha-2.
  String get isoCode => switch (this) {
        MvpCountry.do_ => 'DO',
        MvpCountry.fr => 'FR',
        MvpCountry.es => 'ES',
        MvpCountry.cn => 'CN',
        MvpCountry.us => 'US',
        MvpCountry.gb => 'GB',
        MvpCountry.jp => 'JP',
        MvpCountry.br => 'BR',
        MvpCountry.ca => 'CA',
        MvpCountry.mx => 'MX',
      };

  /// English picker label (UI language catalog may localize later).
  String get displayName => switch (this) {
        MvpCountry.do_ => 'Dominican Republic',
        MvpCountry.fr => 'France',
        MvpCountry.es => 'Spain',
        MvpCountry.cn => 'China',
        MvpCountry.us => 'United States',
        MvpCountry.gb => 'United Kingdom',
        MvpCountry.jp => 'Japan',
        MvpCountry.br => 'Brazil',
        MvpCountry.ca => 'Canada',
        MvpCountry.mx => 'Mexico',
      };

  static const List<MvpCountry> supported = MvpCountry.values;

  static MvpCountry? tryParse(String? raw) {
    final value = raw?.trim().toUpperCase();
    if (value == null || value.isEmpty) return null;
    for (final country in supported) {
      if (country.isoCode == value) return country;
    }
    return null;
  }
}
