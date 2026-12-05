const persianMonths = [
  'فروردین',
  'اردیبهشت',
  'خرداد',
  'تیر',
  'مرداد',
  'شهریور',
  'مهر',
  'آبان',
  'آذر',
  'دی',
  'بهمن',
  'اسفند',
];
const persianDays = [
  'شنبه',
  'یکشنبه',
  'دوشنبه',
  'سه‌شنبه',
  'چهارشنبه',
  'پنجشنبه',
  'جمعه',
];

String fa(Object value) {
  const digits = '۰۱۲۳۴۵۶۷۸۹';
  return value.toString().replaceAllMapped(
    RegExp('[0-9]'),
    (m) => digits[int.parse(m[0]!)],
  );
}

String weekdayName(DateTime value) => persianDays[(value.weekday + 1) % 7];
String timeLabel(DateTime value) => fa(
  '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
);
String dateLabel(DateTime value) {
  final date = JalaliDate.fromGregorian(value);
  return '${fa(date.day)} ${date.monthName} ${fa(date.year)}';
}

/// Arithmetic Solar Hijri conversion for the app's supported years 1200–1600.
/// Converts calendar components; time-of-day is intentionally not carried over.
class JalaliDate {
  final int year, month, day;
  const JalaliDate(this.year, this.month, this.day);
  String get monthName => persianMonths[month - 1];

  factory JalaliDate.fromGregorian(DateTime date) {
    const cumulativeDays = [
      0,
      31,
      59,
      90,
      120,
      151,
      181,
      212,
      243,
      273,
      304,
      334,
    ];
    final adjustedYear = date.month > 2 ? date.year + 1 : date.year;
    var days =
        355666 +
        365 * date.year +
        (adjustedYear + 3) ~/ 4 -
        (adjustedYear + 99) ~/ 100 +
        (adjustedYear + 399) ~/ 400 +
        date.day +
        cumulativeDays[date.month - 1];
    var year = -1595 + 33 * (days ~/ 12053);
    days %= 12053;
    year += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      year += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    return JalaliDate(
      year,
      days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30,
      1 + (days < 186 ? days % 31 : (days - 186) % 30),
    );
  }

  DateTime toGregorian() {
    if (year < 1200 ||
        year > 1600 ||
        month < 1 ||
        month > 12 ||
        day < 1 ||
        day > 31) {
      throw ArgumentError('Unsupported Solar Hijri date');
    }
    final shiftedYear = year + 1595;
    var days =
        -355668 +
        365 * shiftedYear +
        (shiftedYear ~/ 33) * 8 +
        ((shiftedYear % 33 + 3) ~/ 4) +
        day +
        (month < 7 ? (month - 1) * 31 : (month - 7) * 30 + 186);
    var gy = 400 * (days ~/ 146097);
    days %= 146097;
    if (days > 36524) {
      gy += 100 * ((days - 1) ~/ 36524);
      days = (days - 1) % 36524;
      if (days >= 365) days++;
    }
    gy += 4 * (days ~/ 1461);
    days %= 1461;
    if (days > 365) {
      gy += (days - 1) ~/ 365;
      days = (days - 1) % 365;
    }
    var gd = days + 1;
    final lengths = [
      31,
      gy % 4 == 0 && (gy % 100 != 0 || gy % 400 == 0) ? 29 : 28,
      31,
      30,
      31,
      30,
      31,
      31,
      30,
      31,
      30,
      31,
    ];
    var gm = 1;
    while (gm <= 12 && gd > lengths[gm - 1]) {
      gd -= lengths[gm - 1];
      gm++;
    }
    final result = DateTime(gy, gm, gd);
    final check = JalaliDate.fromGregorian(result);
    if (check.year != year || check.month != month || check.day != day) {
      throw ArgumentError('Invalid Solar Hijri date');
    }
    return result;
  }

  static int monthLength(int year, int month) {
    if (month < 1 || month > 12) throw ArgumentError.value(month, 'month');
    if (month <= 6) return 31;
    if (month <= 11) return 30;
    final nextYear = JalaliDate(year + 1, 1, 1).toGregorian();
    final start = JalaliDate(year, 12, 1).toGregorian();
    // Count calendar days independently of historical daylight-saving changes.
    return DateTime.utc(
      nextYear.year,
      nextYear.month,
      nextYear.day,
    ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;
  }
}
