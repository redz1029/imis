class PhHolidays {
  PhHolidays._();

  static final Map<int, Map<DateTime, String>> _cache = {};

  // Local holidays (Cotabato City). I-verify at i-edit kung may dagdag.
  static const List<(int month, int day, String name)> _localFixed = [
    (6, 20, 'Cotabato City Charter Day'),
  ];

  // Nagbabago taon-taon (lunar / proclamation-based). I-update kada taon.
  static final Map<DateTime, String> _movable = {
    // 2026
    DateTime(2026, 2, 17): 'Chinese New Year',
    DateTime(2026, 3, 20): "Eid'l Fitr",
    DateTime(2026, 5, 27): "Eid'l Adha",
    // 2027 (tentative)
    DateTime(2027, 2, 6): 'Chinese New Year',
    DateTime(2027, 3, 10): "Eid'l Fitr",
    DateTime(2027, 5, 17): "Eid'l Adha",
  };

  static DateTime _easter(int y) {
    final a = y % 19;
    final b = y ~/ 100;
    final c = y % 100;
    final d = b ~/ 4;
    final e = b % 4;
    final f = (b + 8) ~/ 25;
    final g = (b - f + 1) ~/ 3;
    final h = (19 * a + b - d - g + 15) % 30;
    final i = c ~/ 4;
    final k = c % 4;
    final l = (32 + 2 * e + 2 * i - h - k) % 7;
    final m = (a + 11 * h + 22 * l) ~/ 451;
    final month = (h + l - 7 * m + 114) ~/ 31;
    final day = ((h + l - 7 * m + 114) % 31) + 1;
    return DateTime(y, month, day);
  }

  static Map<DateTime, String> _forYear(int y) {
    return _cache.putIfAbsent(y, () {
      final s = <DateTime, String>{};

      const fixed = [
        (1, 1, "New Year's Day"),
        (4, 9, 'Araw ng Kagitingan'),
        (5, 1, 'Labor Day'),
        (6, 12, 'Independence Day'),
        (8, 21, 'Ninoy Aquino Day'),
        (11, 1, "All Saints' Day"),
        (11, 2, "All Souls' Day"),
        (11, 30, 'Bonifacio Day'),
        (12, 8, 'Immaculate Conception'),
        (12, 24, 'Christmas Eve'),
        (12, 25, 'Christmas Day'),
        (12, 30, 'Rizal Day'),
        (12, 31, "New Year's Eve"),
      ];
      for (final (m, d, n) in fixed) {
        s[DateTime(y, m, d)] = n;
      }

      // National Heroes Day: last Monday of August
      final aug31 = DateTime(y, 8, 31);
      s[DateTime(y, 8, 31 - (aug31.weekday - 1))] = 'National Heroes Day';

      // Holy Week
      final e = _easter(y);
      s[DateTime(e.year, e.month, e.day - 3)] = 'Maundy Thursday';
      s[DateTime(e.year, e.month, e.day - 2)] = 'Good Friday';
      s[DateTime(e.year, e.month, e.day - 1)] = 'Black Saturday';

      for (final (m, d, n) in _localFixed) {
        s[DateTime(y, m, d)] = n;
      }

      _movable.forEach((d, n) {
        if (d.year == y) s[d] = n;
      });
      return s;
    });
  }

  static String? holidayName(DateTime d) =>
      _forYear(d.year)[DateTime(d.year, d.month, d.day)];

  static List<MapEntry<DateTime, String>> holidaysInMonth(int y, int m) {
    final list =
        _forYear(y).entries.where((e) => e.key.month == m).toList()
          ..sort((a, b) => a.key.compareTo(b.key));
    return list;
  }

  static bool isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

  static bool isHoliday(DateTime d) => holidayName(d) != null;

  static bool isWorkingDay(DateTime d) => !isWeekend(d) && !isHoliday(d);
}
