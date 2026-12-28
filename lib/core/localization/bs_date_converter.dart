import 'package:intl/intl.dart';

enum CalendarMode { ad, bs, dual }

class BsDate {
  const BsDate({
    required this.year,
    required this.month,
    required this.day,
  });

  final int year;
  final int month;
  final int day;

  static const List<String> monthsEn = [
    'Baisakh',
    'Jestha',
    'Ashadh',
    'Shrawan',
    'Bhadra',
    'Ashwin',
    'Kartik',
    'Mangsir',
    'Poush',
    'Magh',
    'Falgun',
    'Chaitra',
  ];

  static const List<String> monthsNe = [
    'बैशाख',
    'जेठ',
    'असार',
    'श्रावण',
    'भाद्र',
    'आश्विन',
    'कार्तिक',
    'मंसिर',
    'पुष',
    'माघ',
    'फाल्गुन',
    'चैत्र',
  ];

  String format({bool nepali = false}) {
    final mName = nepali ? monthsNe[month - 1] : monthsEn[month - 1];
    final dStr = day.toString().padLeft(2, '0');
    final raw = '$dStr $mName $year';
    return nepali ? BsDateConverter.toNepaliDigits(raw) : raw;
  }

  String toIsoLike() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} BS';
}

/// Offline AD <-> Bikram Sambat (BS) converter anchored on 1 Baisakh 2070 BS
/// (14 April 2013 AD) with exact Nepali calendar month lengths through 2090 BS.
class BsDateConverter {
  const BsDateConverter._();

  static final DateTime _anchorAd = DateTime.utc(2013, 4, 14);
  static final DateFormat _adFmt = DateFormat('dd MMM yyyy');

  // Exact days per BS month (Baisakh..Chaitra) for 2070..2090 BS.
  static const Map<int, List<int>> _bsMonthDays = {
    2070: [31, 31, 31, 32, 31, 31, 29, 30, 30, 29, 30, 30],
    2071: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30],
    2072: [31, 32, 31, 32, 31, 30, 30, 29, 30, 29, 30, 30],
    2073: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 31],
    2074: [31, 31, 31, 32, 31, 31, 30, 29, 30, 29, 30, 30],
    2075: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30],
    2076: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 30],
    2077: [31, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31],
    2078: [31, 31, 31, 32, 31, 31, 30, 29, 30, 29, 30, 30],
    2079: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30],
    2080: [31, 32, 31, 32, 31, 30, 30, 30, 29, 29, 30, 30],
    2081: [31, 32, 31, 32, 31, 30, 30, 30, 29, 30, 29, 31],
    2082: [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30],
    2083: [31, 31, 32, 31, 31, 30, 30, 30, 29, 30, 30, 30],
    2084: [31, 31, 32, 31, 31, 30, 30, 30, 29, 30, 30, 30],
    2085: [31, 32, 31, 32, 30, 31, 30, 30, 29, 30, 30, 30],
    2086: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 30, 30],
    2087: [31, 31, 32, 31, 31, 31, 30, 30, 29, 30, 30, 30],
    2088: [30, 31, 32, 32, 30, 31, 30, 30, 29, 30, 30, 30],
    2089: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 30, 30],
    2090: [30, 32, 31, 32, 31, 30, 30, 30, 29, 30, 30, 30],
  };

  static BsDate adToBs(DateTime ad) {
    final targetUtc = DateTime.utc(ad.year, ad.month, ad.day);
    int diffDays = targetUtc.difference(_anchorAd).inDays;

    if (diffDays >= 0) {
      int bsYear = 2070;
      while (true) {
        final months =
            _bsMonthDays[bsYear] ?? const [31, 31, 32, 31, 31, 31, 30, 29, 30, 29, 30, 30];
        final yearDays = months.fold<int>(0, (a, b) => a + b);
        if (diffDays < yearDays) {
          for (int m = 0; m < 12; m++) {
            if (diffDays < months[m]) {
              return BsDate(year: bsYear, month: m + 1, day: diffDays + 1);
            }
            diffDays -= months[m];
          }
        }
        diffDays -= yearDays;
        bsYear++;
        if (bsYear > 2150) break;
      }
    }

    // Fallback approximation for historical dates prior to 2070 BS (+56y 8m 17d).
    final approx = targetUtc.add(const Duration(days: 20714));
    return BsDate(year: approx.year, month: approx.month, day: approx.day);
  }

  static String formatDate(
    DateTime ad, {
    CalendarMode mode = CalendarMode.dual,
    bool nepali = false,
  }) {
    final adText = _adFmt.format(ad);
    switch (mode) {
      case CalendarMode.ad:
        return adText;
      case CalendarMode.bs:
        return adToBs(ad).format(nepali: nepali);
      case CalendarMode.dual:
        final bsText = adToBs(ad).format(nepali: nepali);
        return '$bsText ($adText)';
    }
  }

  static String toNepaliDigits(String input) {
    const devanagari = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    final buffer = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        buffer.write(devanagari[code - 48]);
      } else {
        buffer.writeCharCode(code);
      }
    }
    return buffer.toString();
  }
}
