import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import '../services/app_settings.dart';
import '../services/date_settings.dart';
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  final ThemeMode currentThemeMode;
  final Function(ThemeMode) onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.currentThemeMode,
    required this.onThemeChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late ThemeMode _selectedThemeMode;
  bool _reuseTimerSettings = false;
  bool _notificationEnabled = true;
  late DateFormat _selectedDateFormat;

  @override
  void initState() {
    super.initState();
    _selectedThemeMode = widget.currentThemeMode;
    _selectedDateFormat = DateSettings.currentFormat;
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final reuseSettings = await AppSettings.getReuseTimerSettings();
    final notificationEnabled = await AppSettings.getNotificationEnabled();
    setState(() {
      _reuseTimerSettings = reuseSettings;
      _notificationEnabled = notificationEnabled;
      _selectedDateFormat = DateSettings.currentFormat;
    });
  }

  void _showDateFormatBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey.shade600 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'انتخاب فرمت تاریخ',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Jalali (Shamsi) option
                _buildDateFormatOption(
                  context: context,
                  icon: Icons.calendar_month,
                  title: 'شمسی',
                  subtitle: 'تقویم خورشیدی (جلالی)',
                  example: '۱۴۰۴/۱۰/۱۵',
                  isSelected: _selectedDateFormat == DateFormat.jalali,
                  onTap: () async {
                    setState(() {
                      _selectedDateFormat = DateFormat.jalali;
                    });
                    await DateSettings.setFormat(DateFormat.jalali);
                    MyApp.setLocaleFromDateFormat(true);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 12),

                // Gregorian option
                _buildDateFormatOption(
                  context: context,
                  icon: Icons.calendar_today,
                  title: 'میلادی',
                  subtitle: 'تقویم میلادی (گریگوری)',
                  example: '2026-01-04',
                  isSelected: _selectedDateFormat == DateFormat.gregorian,
                  onTap: () async {
                    setState(() {
                      _selectedDateFormat = DateFormat.gregorian;
                    });
                    await DateSettings.setFormat(DateFormat.gregorian);
                    MyApp.setLocaleFromDateFormat(false);
                    if (context.mounted) Navigator.pop(context);
                  },
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateFormatOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required String example,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isSelected
          ? primaryColor.withValues(alpha: 0.1)
          : Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? primaryColor : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? primaryColor : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isSelected ? primaryColor : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'مثال: $example',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.grey.shade500 : Colors.grey.shade500,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  void _showThemeBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey.shade600 : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'انتخاب ظاهر برنامه',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodyLarge?.color,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),

                // Light mode option
                _buildThemeOption(
                  context: context,
                  icon: Icons.light_mode,
                  title: 'روز',
                  subtitle: 'حالت روشن',
                  isSelected: _selectedThemeMode == ThemeMode.light,
                  onTap: () {
                    setState(() {
                      _selectedThemeMode = ThemeMode.light;
                    });
                    widget.onThemeChanged(ThemeMode.light);
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 12),

                // Dark mode option
                _buildThemeOption(
                  context: context,
                  icon: Icons.dark_mode,
                  title: 'شب',
                  subtitle: 'حالت تاریک',
                  isSelected: _selectedThemeMode == ThemeMode.dark,
                  onTap: () {
                    setState(() {
                      _selectedThemeMode = ThemeMode.dark;
                    });
                    widget.onThemeChanged(ThemeMode.dark);
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(height: 12),

                // System mode option
                _buildThemeOption(
                  context: context,
                  icon: Icons.settings_brightness,
                  title: 'متناسب با سیستم',
                  subtitle: 'تنظیم خودکار بر اساس تنظیمات دستگاه',
                  isSelected: _selectedThemeMode == ThemeMode.system,
                  onTap: () {
                    setState(() {
                      _selectedThemeMode = ThemeMode.system;
                    });
                    widget.onThemeChanged(ThemeMode.system);
                    Navigator.pop(context);
                  },
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeOption({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isSelected
          ? primaryColor.withOpacity(0.1)
          : Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? primaryColor : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: isSelected ? primaryColor : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isSelected ? primaryColor : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(Icons.check_circle, color: primaryColor),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String currentThemeText;
    switch (_selectedThemeMode) {
      case ThemeMode.light:
        currentThemeText = 'روز';
        break;
      case ThemeMode.dark:
        currentThemeText = 'شب';
        break;
      case ThemeMode.system:
      default:
        currentThemeText = 'متناسب با سیستم';
        break;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تنظیمات'),
          centerTitle: true,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Appearance section
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'نمایش',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.palette_outlined),
                    title: const Text('ظاهر برنامه'),
                    subtitle: Text(currentThemeText),
                    trailing: const Icon(Icons.arrow_back_ios, size: 16),
                    onTap: () => _showThemeBottomSheet(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.calendar_month_outlined),
                    title: const Text('فرمت تاریخ'),
                    subtitle: Text(_selectedDateFormat == DateFormat.jalali ? 'شمسی' : 'میلادی'),
                    trailing: const Icon(Icons.arrow_back_ios, size: 16),
                    onTap: () => _showDateFormatBottomSheet(context),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Notification section
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'نوتیفیکیشن',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('نمایش نوتیفیکیشن تایمر'),
                    subtitle: const Text('نمایش تایمر در نوار وضعیت هنگام خروج از برنامه'),
                    value: _notificationEnabled,
                    onChanged: (value) async {
                      if (value) {
                        // Request notification permission when enabling
                        final permission = await FlutterForegroundTask.checkNotificationPermission();
                        if (permission != NotificationPermission.granted) {
                          final result = await FlutterForegroundTask.requestNotificationPermission();
                          if (result != NotificationPermission.granted) {
                            // Permission denied, don't enable
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('برای نمایش نوتیفیکیشن، لطفاً دسترسی را فعال کنید'),
                                ),
                              );
                            }
                            return;
                          }
                        }
                      }
                      setState(() {
                        _notificationEnabled = value;
                      });
                      await AppSettings.setNotificationEnabled(value);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Timer section
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'تایمر',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.repeat),
                    title: const Text('استفاده از تنظیمات قبلی'),
                    subtitle: const Text('پروژه، تسک و نوع فعالیت آخرین تایمر'),
                    value: _reuseTimerSettings,
                    onChanged: (value) async {
                      setState(() {
                        _reuseTimerSettings = value;
                      });
                      await AppSettings.setReuseTimerSettings(value);
                      if (!value) {
                        await AppSettings.clearLastTimerSettings();
                      }
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // About section
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(
                      'درباره',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: Theme.of(context).primaryColor,
                      ),
                    ),
                  ),
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('نسخه برنامه'),
                    subtitle: Text('1.0.0'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

