// Small formatting helpers (kept ASCII so PDF exports render correctly).

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _two(int v) => v.toString().padLeft(2, '0');

/// [day] follows DateTime.weekday: 1 = Monday ... 7 = Sunday.
String dayName(int day) => _days[(day - 1) % 7];

/// Minutes from midnight -> "08:00".
String fmtMinutes(int minutes) => '${_two(minutes ~/ 60)}:${_two(minutes % 60)}';

String fmtDate(DateTime d) => '${_two(d.day)} ${_months[d.month - 1]} ${d.year}';

String fmtTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

String fmtDateTime(DateTime d) => '${fmtDate(d)} ${fmtTime(d)}';

String fmtDuration(Duration d) {
  if (d.isNegative) return '00:00';
  return '${_two(d.inMinutes)}:${_two(d.inSeconds % 60)}';
}

String rm(double v) => 'RM ${v.toStringAsFixed(2)}';

String money(double v) => v.toStringAsFixed(2);

String fmtHours(double h) =>
    h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String initials(String name) {
  final parts = name
      .split(' ')
      .where((p) => p.isNotEmpty && p.toLowerCase() != 'bin' && p.toLowerCase() != 'binti')
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

String monthLabel(int year, int month) => '${_months[month - 1]} $year';

String shortMonth(int month) => _months[(month - 1) % 12];

String compactMoney(double v) {
  if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
  return v.toStringAsFixed(0);
}

/// "18 days left", "Closes today", "Closed 3 days ago".
String daysLeftLabel(DateTime deadline, DateTime now) {
  final d = dateOnly(deadline).difference(dateOnly(now)).inDays;
  if (d > 1) return '$d days left';
  if (d == 1) return '1 day left';
  if (d == 0) return 'Closes today';
  return 'Closed';
}
