/// Money is kept as integer minor units (tiyn) everywhere (BR-05).
String formatMoney(int minor, String currency) {
  final sign = minor < 0 ? '-' : '';
  final abs = minor.abs();
  final major = abs ~/ 100;
  final cents = (abs % 100).toString().padLeft(2, '0');
  return '$sign$major.$cents $currency';
}

/// "5.50" or "5,5" -> 550. Returns null for invalid input.
int? parseMinor(String input) {
  final normalized = input.trim().replaceAll(',', '.');
  final value = double.tryParse(normalized);
  if (value == null || value < 0) return null;
  return (value * 100).round();
}

String two(int n) => n.toString().padLeft(2, '0');
String formatDateTime(DateTime dt) {
  final l = dt.toLocal();
  return '${two(l.day)}.${two(l.month)}.${l.year} ${two(l.hour)}:${two(l.minute)}';
}
