import 'package:intl/intl.dart';
import 'format.dart';

/// Currency metadata: ISO code, symbol and localized display name.
class CurrencyInfo {
  const CurrencyInfo(this.code, this.symbol, this.nameEn, this.nameAr,
      {this.decimals = 2});

  final String code;
  final String symbol;
  final String nameEn;
  final String nameAr;
  final int decimals;

  String name(String languageCode) => switch (languageCode) {
        'ar' => nameAr,
        'fr' => _namesFr[code] ?? nameEn,
        'es' => _namesEs[code] ?? nameEn,
        _ => nameEn,
      };
}

const Map<String, String> _namesFr = {
  'USD': 'Dollar américain', 'EUR': 'Euro', 'GBP': 'Livre sterling',
  'SAR': 'Riyal saoudien', 'AED': 'Dirham des Émirats', 'EGP': 'Livre égyptienne',
  'TRY': 'Livre turque', 'SYP': 'Livre syrienne', 'JOD': 'Dinar jordanien',
  'KWD': 'Dinar koweïtien', 'QAR': 'Riyal qatari', 'BHD': 'Dinar bahreïni',
  'OMR': 'Rial omanais', 'IQD': 'Dinar irakien', 'LBP': 'Livre libanaise',
  'MAD': 'Dirham marocain', 'DZD': 'Dinar algérien', 'TND': 'Dinar tunisien',
  'LYD': 'Dinar libyen', 'SDG': 'Livre soudanaise', 'YER': 'Rial yéménite',
  'CAD': 'Dollar canadien', 'AUD': 'Dollar australien', 'CHF': 'Franc suisse',
  'CNY': 'Yuan chinois', 'JPY': 'Yen japonais', 'INR': 'Roupie indienne',
  'PKR': 'Roupie pakistanaise', 'RUB': 'Rouble russe', 'SEK': 'Couronne suédoise',
  'NOK': 'Couronne norvégienne', 'DKK': 'Couronne danoise', 'PLN': 'Zloty polonais',
  'BRL': 'Réal brésilien', 'MXN': 'Peso mexicain', 'ZAR': 'Rand sud-africain',
  'NGN': 'Naira nigérian', 'KES': 'Shilling kényan', 'USDT': 'Tether (crypto)',
};

const Map<String, String> _namesEs = {
  'USD': 'Dólar estadounidense', 'EUR': 'Euro', 'GBP': 'Libra esterlina',
  'SAR': 'Riyal saudí', 'AED': 'Dírham de los EAU', 'EGP': 'Libra egipcia',
  'TRY': 'Lira turca', 'SYP': 'Libra siria', 'JOD': 'Dinar jordano',
  'KWD': 'Dinar kuwaití', 'QAR': 'Riyal catarí', 'BHD': 'Dinar bahreiní',
  'OMR': 'Rial omaní', 'IQD': 'Dinar iraquí', 'LBP': 'Libra libanesa',
  'MAD': 'Dírham marroquí', 'DZD': 'Dinar argelino', 'TND': 'Dinar tunecino',
  'LYD': 'Dinar libio', 'SDG': 'Libra sudanesa', 'YER': 'Rial yemení',
  'CAD': 'Dólar canadiense', 'AUD': 'Dólar australiano', 'CHF': 'Franco suizo',
  'CNY': 'Yuan chino', 'JPY': 'Yen japonés', 'INR': 'Rupia india',
  'PKR': 'Rupia pakistaní', 'RUB': 'Rublo ruso', 'SEK': 'Corona sueca',
  'NOK': 'Corona noruega', 'DKK': 'Corona danesa', 'PLN': 'Esloti polaco',
  'BRL': 'Real brasileño', 'MXN': 'Peso mexicano', 'ZAR': 'Rand sudafricano',
  'NGN': 'Naira nigeriano', 'KES': 'Chelín keniano', 'USDT': 'Tether (cripto)',
};

/// Locale used for number and date formats.
String numberLocale(String languageCode) =>
    const {'ar', 'fr', 'es'}.contains(languageCode) ? languageCode : 'en';

/// Locale for the digits themselves.
///
/// Latin digits (0-9) in every language is the owner rule: an amount in Arabic
/// reads 1,234.50 with an Arabic symbol, never ١٬٢٣٤٫٥٠. Only the currency
/// symbol and the month name are localized, so the number formatter never takes
/// the Arabic locale while the date formatter still does.
String numericLocale(String languageCode) =>
    languageCode == 'ar' ? 'en' : numberLocale(languageCode);

/// Maps Arabic-Indic (U+0660-U+0669) and Extended Arabic-Indic (U+06F0-U+06F9)
/// digits back to ASCII.
///
/// A date takes its month name from the Arabic locale, and the locale brings
/// its own digits with the name. This puts the digits back to 0-9 and leaves
/// the name alone.
String latinDigits(String text) => text.replaceAllMapped(
      RegExp(r'[\u0660-\u0669\u06F0-\u06F9]'),
      (m) {
        final c = m[0]!.codeUnitAt(0);
        return '${c >= 0x6F0 ? c - 0x6F0 : c - 0x660}';
      },
    );

String _withSymbol(String formatted, CurrencyInfo info, String languageCode) {
  final ascii = info.symbol.codeUnits.every((u) => u < 128);
  if (languageCode == 'ar') return '$formatted\u00A0${info.symbol}';
  if (languageCode == 'fr') return '$formatted\u00A0${ascii ? info.symbol : info.code}';
  return ascii ? '${info.symbol}$formatted' : '${info.code} $formatted';
}

/// Broad currency list so any circle can collect in its own currency.
const List<CurrencyInfo> kCurrencies = [
  CurrencyInfo('USD', r'$', 'US Dollar', 'دولار أمريكي'),
  CurrencyInfo('EUR', '€', 'Euro', 'يورو'),
  CurrencyInfo('GBP', '£', 'British Pound', 'جنيه إسترليني'),
  CurrencyInfo('SAR', 'ر.س', 'Saudi Riyal', 'ريال سعودي'),
  CurrencyInfo('AED', 'د.إ', 'UAE Dirham', 'درهم إماراتي'),
  CurrencyInfo('EGP', 'ج.م', 'Egyptian Pound', 'جنيه مصري'),
  CurrencyInfo('TRY', '₺', 'Turkish Lira', 'ليرة تركية'),
  CurrencyInfo('SYP', 'ل.س', 'Syrian Pound', 'ليرة سورية'),
  CurrencyInfo('JOD', 'د.أ', 'Jordanian Dinar', 'دينار أردني', decimals: 3),
  CurrencyInfo('KWD', 'د.ك', 'Kuwaiti Dinar', 'دينار كويتي', decimals: 3),
  CurrencyInfo('QAR', 'ر.ق', 'Qatari Riyal', 'ريال قطري'),
  CurrencyInfo('BHD', 'د.ب', 'Bahraini Dinar', 'دينار بحريني', decimals: 3),
  CurrencyInfo('OMR', 'ر.ع', 'Omani Rial', 'ريال عماني', decimals: 3),
  CurrencyInfo('IQD', 'ع.د', 'Iraqi Dinar', 'دينار عراقي', decimals: 0),
  CurrencyInfo('LBP', 'ل.ل', 'Lebanese Pound', 'ليرة لبنانية', decimals: 0),
  CurrencyInfo('MAD', 'د.م', 'Moroccan Dirham', 'درهم مغربي'),
  CurrencyInfo('DZD', 'د.ج', 'Algerian Dinar', 'دينار جزائري'),
  CurrencyInfo('TND', 'د.ت', 'Tunisian Dinar', 'دينار تونسي', decimals: 3),
  CurrencyInfo('LYD', 'د.ل', 'Libyan Dinar', 'دينار ليبي', decimals: 3),
  CurrencyInfo('SDG', 'ج.س', 'Sudanese Pound', 'جنيه سوداني'),
  CurrencyInfo('YER', 'ر.ي', 'Yemeni Rial', 'ريال يمني', decimals: 0),
  CurrencyInfo('CAD', r'C$', 'Canadian Dollar', 'دولار كندي'),
  CurrencyInfo('AUD', r'A$', 'Australian Dollar', 'دولار أسترالي'),
  CurrencyInfo('CHF', 'CHF', 'Swiss Franc', 'فرنك سويسري'),
  CurrencyInfo('CNY', '¥', 'Chinese Yuan', 'يوان صيني'),
  CurrencyInfo('JPY', '¥', 'Japanese Yen', 'ين ياباني', decimals: 0),
  CurrencyInfo('INR', '₹', 'Indian Rupee', 'روبية هندية'),
  CurrencyInfo('PKR', 'Rs', 'Pakistani Rupee', 'روبية باكستانية', decimals: 0),
  CurrencyInfo('RUB', '₽', 'Russian Ruble', 'روبل روسي'),
  CurrencyInfo('SEK', 'kr', 'Swedish Krona', 'كرونة سويدية'),
  CurrencyInfo('NOK', 'kr', 'Norwegian Krone', 'كرونة نرويجية'),
  CurrencyInfo('DKK', 'kr', 'Danish Krone', 'كرونة دنماركية'),
  CurrencyInfo('PLN', 'zł', 'Polish Zloty', 'زلوتي بولندي'),
  CurrencyInfo('BRL', r'R$', 'Brazilian Real', 'ريال برازيلي'),
  CurrencyInfo('MXN', r'M$', 'Mexican Peso', 'بيزو مكسيكي'),
  CurrencyInfo('ZAR', 'R', 'South African Rand', 'راند جنوب أفريقيا'),
  CurrencyInfo('NGN', '₦', 'Nigerian Naira', 'نايرا نيجيرية'),
  CurrencyInfo('KES', 'KSh', 'Kenyan Shilling', 'شلن كيني'),
  CurrencyInfo('USDT', 'USDT', 'Tether (crypto)', 'تيثر (عملة رقمية)'),
];

CurrencyInfo currencyInfo(String code) => kCurrencies.firstWhere(
      (c) => c.code == code,
      orElse: () => CurrencyInfo(code, code, code, code),
    );

/// Formats [amount] in [currencyCode] for [languageCode], e.g. `$1,250.00`
/// or `1,250.00 ر.س` - Latin digits in every language, with only the symbol
/// localized (owner rule).
String formatMoney(double amount, String currencyCode, String languageCode) {
  final info = currencyInfo(currencyCode);
  final locale = numericLocale(languageCode);
  final formatted = info.decimals == 2
      ? formatNumberIn(amount, locale, pattern: '#,##0.00')
      : formatNumberIn(amount, locale, pattern: '#,##0.${'0' * info.decimals}');
  return _withSymbol(formatted, info, languageCode);
}

/// Compact money format without decimals when the value is whole.
String formatMoneyCompact(double amount, String currencyCode, String languageCode) {
  final info = currencyInfo(currencyCode);
  final locale = numericLocale(languageCode);
  final hasFraction = amount != amount.roundToDouble();
  final pattern = info.decimals == 0 || !hasFraction ? '#,##0' : '#,##0.00';
  final formatted = formatNumberIn(amount, locale, pattern: pattern);
  return _withSymbol(formatted, info, languageCode);
}

/// Formats an ISO date key (yyyy-MM-dd) as a readable local date.
String formatDate(String key, String languageCode) {
  if (key.isEmpty) return '';
  try {
    final p = key.split('-').map(int.parse).toList();
    final d = DateTime(p[0], p[1], p[2]);
    // The Arabic month name, with the digits put back to 0-9: the owner rule
    // localizes the month and nothing else.
    return latinDigits(DateFormat.yMMMd(numberLocale(languageCode)).format(d));
  } catch (_) {
    return key;
  }
}
