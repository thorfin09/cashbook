/// Supported currencies with exact minor-unit scaling (no floating point math).
class CurrencyConfig {
  const CurrencyConfig({
    required this.code,
    required this.symbol,
    required this.name,
    required this.locale,
    required this.decimalDigits,
  });

  final String code;
  final String symbol;
  final String name;
  final String locale;
  final int decimalDigits;

  int get minorUnitsFactor {
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    return factor;
  }

  static const CurrencyConfig inr = CurrencyConfig(
    code: 'INR',
    symbol: '₹',
    name: 'Indian Rupee',
    locale: 'en_IN',
    decimalDigits: 2,
  );

  static const CurrencyConfig usd = CurrencyConfig(
    code: 'USD',
    symbol: '\$',
    name: 'US Dollar',
    locale: 'en_US',
    decimalDigits: 2,
  );

  static const CurrencyConfig eur = CurrencyConfig(
    code: 'EUR',
    symbol: '€',
    name: 'Euro',
    locale: 'en_IE',
    decimalDigits: 2,
  );

  static const CurrencyConfig gbp = CurrencyConfig(
    code: 'GBP',
    symbol: '£',
    name: 'British Pound',
    locale: 'en_GB',
    decimalDigits: 2,
  );

  static const CurrencyConfig aed = CurrencyConfig(
    code: 'AED',
    symbol: 'د.إ',
    name: 'UAE Dirham',
    locale: 'en_AE',
    decimalDigits: 2,
  );

  static const CurrencyConfig jpy = CurrencyConfig(
    code: 'JPY',
    symbol: '¥',
    name: 'Japanese Yen',
    locale: 'ja_JP',
    decimalDigits: 0,
  );

  static const CurrencyConfig sgd = CurrencyConfig(
    code: 'SGD',
    symbol: 'S\$',
    name: 'Singapore Dollar',
    locale: 'en_SG',
    decimalDigits: 2,
  );

  static const List<CurrencyConfig> supported = [
    inr,
    usd,
    eur,
    gbp,
    aed,
    sgd,
    jpy,
  ];

  static CurrencyConfig fromCode(String? code) {
    return supported.firstWhere(
      (c) => c.code == code,
      orElse: () => inr,
    );
  }
}
