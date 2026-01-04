import 'package:shared_preferences/shared_preferences.dart';
import 'package:shamsi_date/shamsi_date.dart';

enum DateFormat { jalali, gregorian }

class DateSettings {
  static const String _key = 'date_format';
  static DateFormat _currentFormat = DateFormat.jalali;

  static DateFormat get currentFormat => _currentFormat;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_key);
    _currentFormat = value == 'gregorian' ? DateFormat.gregorian : DateFormat.jalali;
  }

  static Future<void> setFormat(DateFormat format) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, format == DateFormat.gregorian ? 'gregorian' : 'jalali');
    _currentFormat = format;
  }

  static bool get isJalali => _currentFormat == DateFormat.jalali;

  /// Convert DateTime to display string based on current format
  static String formatDate(DateTime date) {
    if (_currentFormat == DateFormat.jalali) {
      final jalali = Jalali.fromDateTime(date);
      return '${jalali.year}/${jalali.month.toString().padLeft(2, '0')}/${jalali.day.toString().padLeft(2, '0')}';
    } else {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }
  }

  /// Convert DateTime to display string with time
  static String formatDateTime(DateTime date) {
    final time = '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    if (_currentFormat == DateFormat.jalali) {
      final jalali = Jalali.fromDateTime(date);
      return '${jalali.year}/${jalali.month.toString().padLeft(2, '0')}/${jalali.day.toString().padLeft(2, '0')} $time';
    } else {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} $time';
    }
  }

  /// Format time only (HH:mm)
  static String formatTime(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  /// Convert date string from API (yyyy-MM-dd) to display format
  static String formatDateString(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return formatDate(date);
    } catch (e) {
      return dateStr;
    }
  }

  /// Convert datetime string from API to display format
  static String formatDateTimeString(String? dateTimeStr) {
    if (dateTimeStr == null || dateTimeStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateTimeStr);
      return formatDateTime(date);
    } catch (e) {
      return dateTimeStr;
    }
  }

  /// Convert Jalali to Gregorian DateTime
  static DateTime jalaliToGregorian(int year, int month, int day) {
    final jalali = Jalali(year, month, day);
    return jalali.toGregorian().toDateTime();
  }

  /// Convert Gregorian DateTime to Jalali
  static Jalali gregorianToJalali(DateTime date) {
    return Jalali.fromDateTime(date);
  }

  /// Get today in Jalali
  static Jalali get todayJalali => Jalali.now();

  /// Get current format label in Persian
  static String get currentFormatLabel {
    return _currentFormat == DateFormat.jalali ? 'شمسی' : 'میلادی';
  }
}

