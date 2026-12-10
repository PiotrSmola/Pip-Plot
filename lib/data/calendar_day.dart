// Local calendar days stored as YYYY-MM-DD strings, so recorded dates never
// shift with the time zone.
String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

String today() => dayKey(DateTime.now());

bool isValidDay(Object? text) {
  if (text is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
    return false;
  }
  final parsed = DateTime.tryParse(text);
  return parsed != null &&
      parsed.year >= 1800 &&
      parsed.year <= 2250 &&
      dayKey(parsed) == text;
}

DateTime parseDay(String day) => DateTime.parse(day);

DateTime shiftDay(DateTime day, int offset) =>
    DateTime(day.year, day.month, day.day + offset);
