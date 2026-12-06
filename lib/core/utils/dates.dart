/// Date helpers. Dates are stored as local `yyyy-MM-dd`, appointments as local `yyyy-MM-ddTHH:mm`
/// (same as the prototype), so they never shift with time zones.
String _p2(int n) => n < 10 ? '0$n' : '$n';

String ymd(DateTime d) => '${d.year}-${_p2(d.month)}-${_p2(d.day)}';
String isoLocal(DateTime d) => '${ymd(d)}T${_p2(d.hour)}:${_p2(d.minute)}';
String ym(DateTime d) => '${d.year}-${_p2(d.month)}';

/// Parses `yyyy-MM-dd` or `yyyy-MM-ddTHH:mm` as local time. Returns null for empty/invalid.
DateTime? parseLocal(String? s) {
  if (s == null || s.isEmpty) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2}))?').firstMatch(s);
  if (m == null) return null;
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), int.tryParse(m[4] ?? '') ?? 0,
      int.tryParse(m[5] ?? '') ?? 0);
}

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n, d.hour, d.minute);

/// Whole days between today and [d] (0 = today, 1 = tomorrow ...).
int dayDiff(DateTime d, [DateTime? now]) {
  final n = now ?? DateTime.now();
  return DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(n.year, n.month, n.day)).inDays;
}

String shiftYm(String ymStr, int k) {
  final p = ymStr.split('-');
  final d = DateTime(int.parse(p[0]), int.parse(p[1]) + k, 1);
  return ym(d);
}

DateTime ymToDate(String ymStr) {
  final p = ymStr.split('-');
  return DateTime(int.parse(p[0]), int.parse(p[1]), 1);
}

/// `ymStr == 'all'` matches everything; otherwise compare the month part of a yyyy-MM-dd string.
bool inPeriod(String? date, String ymStr) => ymStr == 'all' || (date ?? '').startsWith(ymStr);
