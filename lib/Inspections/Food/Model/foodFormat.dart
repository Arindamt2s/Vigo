/// Date and time text used by the food inspection screens and the PDF.
abstract final class FoodFormat {
  static String _two(int n) => n.toString().padLeft(2, '0');

  /// For the database: 2026-12-24
  static String dbDate(DateTime d) => '${d.year}-${_two(d.month)}-${_two(d.day)}';

  /// For the database: 17:55
  static String dbTime(int hour, int minute) => '${_two(hour)}:${_two(minute)}';

  /// "2026-12-24" gives "12/24/2026".
  static String date(String db) {
    final d = DateTime.tryParse(db);
    return d == null ? db : '${_two(d.month)}/${_two(d.day)}/${d.year}';
  }

  /// "17:55" gives "05:55 PM".
  static String time(String db) {
    final total = minutes(db);
    if (total == null) return db;
    final hour = total ~/ 60;
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    return '${_two(hour12)}:${_two(total % 60)} ${hour < 12 ? 'AM' : 'PM'}';
  }

  /// Minutes since midnight, or null when [db] is empty.
  static int? minutes(String db) {
    final parts = db.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    return hour == null || minute == null ? null : hour * 60 + minute;
  }
}
