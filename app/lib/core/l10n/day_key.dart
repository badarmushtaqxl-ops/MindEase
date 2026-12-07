/// A calendar day as the backend writes it: "2026-12-07" (the phone's local
/// day; the backend's day is Asia/Karachi, the same for our students).
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime today() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}
