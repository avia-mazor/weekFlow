class DateHelper {
  DateHelper._();

  // DateTime.weekday mapping: 1=Mon ... 7=Sun
  static const _dayNames = {
    1: 'יום שני',
    2: 'יום שלישי',
    3: 'יום רביעי',
    4: 'יום חמישי',
    5: 'יום שישי',
    6: 'שבת',
    7: 'יום ראשון',
  };

  static const _shortDayNames = {
    1: 'שני',
    2: 'שלישי',
    3: 'רביעי',
    4: 'חמישי',
    5: 'שישי',
    6: 'שבת',
    7: 'ראשון',
  };

  static const _monthNames = [
    '',
    'ינואר',
    'פברואר',
    'מרץ',
    'אפריל',
    'מאי',
    'יוני',
    'יולי',
    'אוגוסט',
    'ספטמבר',
    'אוקטובר',
    'נובמבר',
    'דצמבר',
  ];

  static String dayName(int weekday) => _dayNames[weekday] ?? '';
  static String shortDayName(int weekday) => _shortDayNames[weekday] ?? '';
  static String monthName(int month) => _monthNames[month];

  static String formatDate(DateTime date) => '${date.day} ב${monthName(date.month)}';

  static String formatDateFull(DateTime date) =>
      '${dayName(date.weekday)}, ${date.day} ב${monthName(date.month)}';

  // Week starts on Sunday (Jewish/Israeli calendar).
  static DateTime startOfWeek(DateTime date) {
    final daysSinceSunday = date.weekday % 7; // Sun=7 -> 0
    return DateTime(date.year, date.month, date.day - daysSinceSunday);
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool isToday(DateTime date) => isSameDay(date, DateTime.now());

  static bool isYesterday(DateTime date) {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return isSameDay(date, yesterday);
  }

  // 0-based index with Sunday first: 0=Sun ... 6=Sat
  static int toZeroBased(int weekday) => weekday % 7;

  // 0-based index (0=Sun ... 6=Sat) to short Hebrew day name
  static String zeroBasedToShortName(int index) {
    const weekdayByIndex = [7, 1, 2, 3, 4, 5, 6];
    if (index < 0 || index >= weekdayByIndex.length) return '';
    return _shortDayNames[weekdayByIndex[index]] ?? '';
  }
}
