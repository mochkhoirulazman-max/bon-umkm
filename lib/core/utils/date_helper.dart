import '../../data/models/opname.dart';
import '../../data/models/transaction.dart';

class DateHelper {
  DateHelper._();

  static const List<String> _dayNames = <String>[
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _monthNames = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agt',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String toLocalDateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime parseLocalDate(String ymd) {
    final parts = ymd.split('-');
    if (parts.length != 3) return DateTime.now();
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts[1]) ?? 1;
    final d = int.tryParse(parts[2]) ?? 1;
    return DateTime(y, m, d);
  }

  static String formatFullDate(String ymd) {
    final today = toLocalDateKey(DateTime.now());
    final yesterday = toLocalDateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    if (ymd == today) return 'Hari Ini • ${formatShortDate(ymd)}';
    if (ymd == yesterday) return 'Kemarin • ${formatShortDate(ymd)}';
    final dt = parseLocalDate(ymd);
    final day = _dayNames[(dt.weekday - 1).clamp(0, 6)];
    return '$day, ${formatShortDate(ymd)}';
  }

  static String formatShortDate(String ymd) {
    final dt = parseLocalDate(ymd);
    final month = _monthNames[(dt.month - 1).clamp(0, 11)];
    return '${dt.day} $month ${dt.year}';
  }

  static String formatTimeFromIso(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  static ({String? startDate, String? endDate}) rangeForPeriod(
    PeriodFilter filter, {
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    switch (filter) {
      case PeriodFilter.hariIni:
        final key = toLocalDateKey(today);
        return (startDate: key, endDate: key);
      case PeriodFilter.mingguIni:
        final monday = today.subtract(Duration(days: today.weekday - 1));
        return (
          startDate: toLocalDateKey(monday),
          endDate: toLocalDateKey(today),
        );
      case PeriodFilter.bulanIni:
        final start = DateTime(today.year, today.month, 1);
        final end = DateTime(today.year, today.month + 1, 0);
        return (
          startDate: toLocalDateKey(start),
          endDate: toLocalDateKey(end),
        );
      case PeriodFilter.tahunIni:
        final start = DateTime(today.year, 1, 1);
        final end = DateTime(today.year, 12, 31);
        return (
          startDate: toLocalDateKey(start),
          endDate: toLocalDateKey(end),
        );
      case PeriodFilter.semua:
        return (startDate: null, endDate: null);
    }
  }

  static String nextRecurringDate(
    String currentYmd,
    RecurringFrequency frequency,
  ) {
    final dt = parseLocalDate(currentYmd);
    switch (frequency) {
      case RecurringFrequency.harian:
        return toLocalDateKey(dt.add(const Duration(days: 1)));
      case RecurringFrequency.mingguan:
        return toLocalDateKey(dt.add(const Duration(days: 7)));
      case RecurringFrequency.bulanan:
        final targetMonth = dt.month + 1;
        final targetYear = dt.year + ((targetMonth - 1) ~/ 12);
        final normMonth = ((targetMonth - 1) % 12) + 1;
        final maxDay = DateTime(targetYear, normMonth + 1, 0).day;
        final safeDay = dt.day > maxDay ? maxDay : dt.day;
        return toLocalDateKey(DateTime(targetYear, normMonth, safeDay));
      case RecurringFrequency.tahunan:
        final maxDay = DateTime(dt.year + 1, dt.month + 1, 0).day;
        final safeDay = dt.day > maxDay ? maxDay : dt.day;
        return toLocalDateKey(DateTime(dt.year + 1, dt.month, safeDay));
    }
  }
}
