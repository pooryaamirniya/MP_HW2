import 'package:flutter_test/flutter_test.dart';
import 'package:campus_life/core/persian_date.dart';

void main() {
  test('known Nowruz dates and leap Esfand convert correctly', () {
    final nowruz = JalaliDate.fromGregorian(DateTime(2024, 3, 20));
    expect([nowruz.year, nowruz.month, nowruz.day], [1403, 1, 1]);
    expect(JalaliDate(1404, 1, 1).toGregorian(), DateTime(2025, 3, 21));
    expect(JalaliDate(1405, 8, 22).toGregorian(), DateTime(2026, 11, 13));
    expect(JalaliDate.monthLength(1403, 12), 30);
    expect(JalaliDate.monthLength(1404, 12), 29);
    expect(() => JalaliDate(1404, 12, 30).toGregorian(), throwsArgumentError);
  });

  test('daily round trips cross leap years and month boundaries', () {
    final first = DateTime(2020, 1, 1);
    for (var offset = 0; offset < 3653; offset++) {
      final day = DateTime(first.year, first.month, first.day + offset);
      final jalali = JalaliDate.fromGregorian(day);
      expect(jalali.toGregorian(), day, reason: 'round trip $day');
      expect(
        jalali.day,
        inInclusiveRange(1, JalaliDate.monthLength(jalali.year, jalali.month)),
      );
    }
  });

  test('Persian labels use local calendar and Persian digits', () {
    expect(fa('401170518'), '۴۰۱۱۷۰۵۱۸');
    expect(dateLabel(DateTime(2026, 11, 13)), '۲۲ آبان ۱۴۰۵');
    expect(weekdayName(DateTime(2026, 11, 13)), 'جمعه');
    expect(timeLabel(DateTime(2026, 11, 13, 8, 5)), '۰۸:۰۵');
  });
}
