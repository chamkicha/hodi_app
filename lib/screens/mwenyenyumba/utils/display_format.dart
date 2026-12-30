String displayDate(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return '—';
  final text = value.toString();
  final parsed = DateTime.tryParse(text);
  if (parsed == null) return text;
  // Date-only values must not shift due to timezone conversion.
  final d = text.length >= 10 && RegExp(r'^\d{4}-\d{2}-\d{2}').hasMatch(text)
      ? text.substring(0, 10).split('-') : null;
  if (d != null) return '${d[2]}/${d[1]}/${d[0]}';
  return '${parsed.day.toString().padLeft(2, '0')}/${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

String displayAmount(dynamic value) {
  final number = num.tryParse('${value ?? 0}');
  if (number == null) return '${value ?? '—'}';
  final parts = number.toStringAsFixed(2).split('.');
  return '${parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')}.${parts[1]}';
}
