/// Formats integer paise as rupees with Indian digit grouping, e.g. 12345678
/// paise -> `₹1,23,456.78`. Whole-rupee amounts drop the decimals.
String formatRupees(int paise, {bool sign = false}) {
  final neg = paise < 0;
  final abs = paise.abs();
  final rupees = abs ~/ 100;
  final p = abs % 100;
  final s = rupees.toString();
  String grouped;
  if (s.length <= 3) {
    grouped = s;
  } else {
    final head = s.substring(0, s.length - 3);
    final tail = s.substring(s.length - 3);
    final buf = StringBuffer();
    for (var i = 0; i < head.length; i++) {
      if (i > 0 && (head.length - i) % 2 == 0) buf.write(',');
      buf.write(head[i]);
    }
    grouped = '$buf,$tail';
  }
  final body = p == 0 ? grouped : '$grouped.${p.toString().padLeft(2, '0')}';
  final prefix = neg ? '-' : (sign ? '+' : '');
  return '$prefix₹$body';
}

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String monthName(int month) => _months[month - 1];
String monthShort(int month) => _months[month - 1].substring(0, 3);
String monthLabel(DateTime d) => '${monthName(d.month)} ${d.year}';

String formatDate(DateTime d) => '${d.day} ${monthShort(d.month)} ${d.year}';

/// Parses a rupee amount typed by the user ("1,250.5") into paise, or null.
int? parseRupeesToPaise(String input) {
  final t = input.replaceAll(',', '').replaceAll('₹', '').trim();
  final m = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(t);
  if (m == null) return null;
  final rupees = int.parse(m.group(1)!);
  final frac = (m.group(2) ?? '').padRight(2, '0');
  return rupees * 100 + (frac.isEmpty ? 0 : int.parse(frac));
}
