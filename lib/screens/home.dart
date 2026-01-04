import 'package:flutter/material.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';
import '../services/erpnext_api.dart';
import '../services/auth_storage.dart';
import '../services/app_settings.dart';
import '../services/timer_notification_service.dart';
import '../services/date_settings.dart';
import 'task_detail_screen.dart';
import 'settings_screen.dart';
import '../main.dart';

class HomeScreen extends StatefulWidget {
  final String? user;
  final String? site;
  final String? cookie;

  const HomeScreen({
    super.key,
    this.user,
    this.site,
    this.cookie,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 2; // شروع از تب تایم

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // عناوین تب‌ها (به ترتیب از راست به چپ)
    final tabTitles = ['کاربر', 'پروژه ها', 'تایم', 'تسک ها', 'گزارش'];

    // صفحات مربوط به هر تب (به ترتیب از راست به چپ)
    final pages = <Widget>[
      _UserPage(user: widget.user, site: widget.site, cookie: widget.cookie),
      _ProjectsPage(
        site: widget.site,
        cookie: widget.cookie,
      ),
      _TimePage(site: widget.site, cookie: widget.cookie, user: widget.user),
      _TasksPage(site: widget.site, cookie: widget.cookie),
      const _ReportsPage(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        // Hide AppBar only for Time tab (index 2)
        appBar: _selectedIndex == 2 ? null : AppBar(
          title: Text(tabTitles[_selectedIndex]),
          centerTitle: false,
        ),
        body: pages[_selectedIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.person),
              label: 'کاربر',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.business_center),
              label: 'پروژه ها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.access_time),
              label: 'تایم',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list_alt),
              label: 'تسک ها',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'گزارش',
            ),
          ],
        ),
      ),
    );
  }
}

// تب «کاربر» – نمایش اطلاعات کاربر
class _UserPage extends StatefulWidget {
  final String? user;
  final String? site;
  final String? cookie;

  const _UserPage({this.user, this.site, this.cookie});

  @override
  State<_UserPage> createState() => _UserPageState();
}

class _UserPageState extends State<_UserPage> {
  bool _isLoggingOut = false;

  Future<void> _handleLogout() async {
    setState(() {
      _isLoggingOut = true;
    });

    try {
      // Call API logout
      if (widget.site != null && widget.cookie != null) {
        await ErpNextApi.logout(widget.site!, widget.cookie!);
      }

      // Clear stored session/token
      await AuthStorage.clearActiveSession();

      if (!mounted) return;

      // Navigate to login screen
      Navigator.of(context).pushReplacementNamed('/');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در خروج: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'اطلاعات کاربر',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            textAlign: TextAlign.right,
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('نام کاربر: ${widget.user ?? 'نامشخص'}',
                      textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  const Text('ایمیل: -', textAlign: TextAlign.right),
                  const SizedBox(height: 8),
                  const Text('نقش: -', textAlign: TextAlign.right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Settings button
          Card(
            child: ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('تنظیمات'),
              trailing: const Icon(Icons.arrow_back_ios, size: 16),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => SettingsScreen(
                      currentThemeMode: MyApp.getThemeMode(),
                      onThemeChanged: (mode) {
                        MyApp.setThemeMode(mode);
                      },
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isLoggingOut ? null : _handleLogout,
            icon: _isLoggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            label: Text(_isLoggingOut ? 'در حال خروج...' : 'خروج'),
          ),
        ],
      ),
    );
  }
}

// تب «پروژه ها» – گرفتن پروژه‌ها از ERPNext
class _ProjectsPage extends StatefulWidget {
  final String? site;
  final String? cookie;

  const _ProjectsPage({
    this.site,
    this.cookie,
  });

  @override
  State<_ProjectsPage> createState() => _ProjectsPageState();
}

class _ProjectsPageState extends State<_ProjectsPage> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadProjects();
  }

  Future<List<Map<String, dynamic>>> _loadProjects() async {
    if (widget.site == null ||
        widget.site!.isEmpty ||
        widget.cookie == null ||
        widget.cookie!.isEmpty) {
      throw Exception('اطلاعات سشن (site/cookie) در دسترس نیست.');
    }

    return ErpNextApi.getUserProjects(widget.site!, widget.cookie!);
  }

  Future<void> _refreshProjects() async {
    setState(() {
      _future = _loadProjects();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshProjects,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: Center(
                    child: Text(
                      'خطا در دریافت پروژه‌ها:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }
            final projects = snapshot.data ?? <Map<String, dynamic>>[];
            if (projects.isEmpty) {
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: const Center(
                    child: Text('هیچ پروژه‌ای یافت نشد.'),
                  ),
                ),
              );
            }

            return ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              itemCount: projects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final p = projects[index];
                final name = p['name']?.toString() ?? '';
                final projectName = p['project_name']?.toString() ?? name;
                final status = p['status']?.toString() ?? '';

                return Card(
                  child: ListTile(
                    title: Text(
                      projectName,
                      textAlign: TextAlign.right,
                    ),
                    subtitle: Text(
                      'کد: $name${status.isNotEmpty ? ' | وضعیت: $status' : ''}',
                      textAlign: TextAlign.right,
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

// تب «تایم» - استایل Stopwatch
class _TimePage extends StatefulWidget {
  final String? site;
  final String? cookie;
  final String? user;

  const _TimePage({this.site, this.cookie, this.user});

  @override
  State<_TimePage> createState() => _TimePageState();
}

class _TimePageState extends State<_TimePage> with TickerProviderStateMixin, WidgetsBindingObserver {
  // Timer state
  bool _isTimerRunning = false;
  bool _hasActiveTimesheet = false;
  String? _activeTimesheetName;
  int _currentTimeLogIndex = -1;

  // Stopwatch for UI
  final Stopwatch _stopwatch = Stopwatch();
  late AnimationController _tickController;

  // Total hours from today's timesheets
  double _totalTodayHours = 0.0;

  // List of today's time logs for display
  List<Map<String, dynamic>> _todayTimeLogs = [];

  // Employee ID
  String? _employeeId;
  bool _isLoading = true;
  bool _isInitialDataLoaded = false; // تا وقتی این true نشود، skeleton نمایش داده می‌شود
  String? _errorMessage;

  // Lists for dropdown
  List<Map<String, dynamic>> _projects = [];
  List<Map<String, dynamic>> _tasks = [];
  List<String> _activityTypes = [];

  // Current timer info
  String? _currentProject;
  String? _currentTask;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tickController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    )..addListener(() {
        if (_isTimerRunning) {
          setState(() {});
        }
      });
    _tickController.repeat();
    _loadInitialData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tickController.dispose();
    _stopwatch.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // App came back to foreground, stop notification and check for active timer
      TimerNotificationService.stopTimer();
      _checkActiveTimesheet();
    } else if (state == AppLifecycleState.paused) {
      // App went to background, show notification if there's an active draft timesheet
      _startNotificationIfNeeded();
    }
  }

  Future<void> _startNotificationIfNeeded() async {
    if (!_hasActiveTimesheet) return;

    // Check if notification is enabled in settings
    final notificationEnabled = await AppSettings.getNotificationEnabled();
    if (!notificationEnabled) return;

    // Calculate start time for notification
    DateTime startTime;
    if (_useStartTimeForTimer && _timerStartTime != null) {
      startTime = _timerStartTime!;
    } else if (_isTimerRunning) {
      // Calculate from stopwatch
      startTime = DateTime.now().subtract(_stopwatch.elapsed);
    } else {
      // Use current time as fallback - no active timer
      startTime = DateTime.now();
    }

    // Total hours before current timer started
    // This is the sum of all completed time logs today
    final totalHoursBeforeTimer = _isTimerRunning ? _totalTodayHours : _totalTodayHours;

    await TimerNotificationService.startTimer(
      startTime: startTime,
      totalHoursBeforeTimer: totalHoursBeforeTimer,
      hasActiveTimesheet: _hasActiveTimesheet,
      isTimerRunning: _isTimerRunning,
      onDataReceived: _handleNotificationData,
    );
  }

  void _handleNotificationData(Map<String, dynamic> data) {
    final action = data['action'];
    if (action == null) return;

    switch (action) {
      case 'complete':
        _stopTimer();
        break;
      case 'start_timer':
        _showTimerBottomSheet();
        break;
      case 'submit':
        _submitTimesheet();
        break;
    }
  }

  Future<void> _loadInitialData() async {
    if (widget.site == null || widget.cookie == null || widget.user == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'اطلاعات سشن در دسترس نیست';
      });
      return;
    }

    try {
      // Get employee ID
      final empId = await ErpNextApi.getEmployeeId(
        widget.site!,
        widget.cookie!,
        widget.user!,
      );

      // Get projects
      final projects = await ErpNextApi.getUserProjects(widget.site!, widget.cookie!);

      // Get activity types
      final activityTypes = await ErpNextApi.getActivityTypes(widget.site!, widget.cookie!);

      setState(() {
        _employeeId = empId;
        _projects = projects;
        _activityTypes = activityTypes;
        _isLoading = false;
        if (empId == null) {
          _errorMessage = 'کارمند یافت نشد. لطفا پروفایل کارمند خود را بررسی کنید.';
          _isInitialDataLoaded = true; // برای نمایش خطا
        }
      });

      // Check for active timesheet
      await _checkActiveTimesheet();
    } catch (e) {
      setState(() {
        _isLoading = false;
        _isInitialDataLoaded = true; // برای نمایش خطا
        _errorMessage = 'خطا در بارگذاری: $e';
      });
    }
  }

  Future<void> _checkActiveTimesheet() async {
    if (_employeeId == null) return;

    try {
      final timesheets = await ErpNextApi.getTodayTimesheets(
        widget.site!,
        widget.cookie!,
        _employeeId!,
      );

      double totalHours = 0.0;
      List<Map<String, dynamic>> groupedTimesheets = [];

      // Reset active timesheet tracking
      bool foundDraftTimesheet = false;
      String? draftTimesheetName;

      // For resuming active timer
      bool foundActiveTimer = false;
      String? activeTimerFromTime;
      int activeTimerLogIndex = -1;
      String? activeTimerProject;
      String? activeTimerTask;

      for (var ts in timesheets) {
        final detail = await ErpNextApi.getTimesheetDetail(
          widget.site!,
          widget.cookie!,
          ts['name'],
        );
        if (detail != null) {
          final timeLogs = detail['time_logs'] as List?;
          List<Map<String, dynamic>> logs = [];
          if (timeLogs != null) {
            for (int i = 0; i < timeLogs.length; i++) {
              final log = timeLogs[i];
              totalHours += (log['hours'] as num?)?.toDouble() ?? 0.0;
              logs.add(Map<String, dynamic>.from(log as Map));

              // Check if this time log is not completed (active timer)
              final completed = log['completed'] ?? 0;
              if (completed == 0 && !foundActiveTimer && (detail['docstatus'] ?? 0) == 0) {
                foundActiveTimer = true;
                activeTimerFromTime = log['from_time']?.toString();
                activeTimerLogIndex = i;
                activeTimerProject = log['project']?.toString();
                activeTimerTask = log['task']?.toString();
                draftTimesheetName = ts['name'];
              }
            }
          }

          // Add timesheet with its time logs
          groupedTimesheets.add({
            'name': ts['name'],
            'docstatus': detail['docstatus'] ?? 0,
            'status': detail['status'] ?? 'Draft',
            'time_logs': logs,
          });

          // Check if this is a draft timesheet (can add more time logs)
          if ((detail['docstatus'] ?? 0) == 0 && !foundDraftTimesheet) {
            foundDraftTimesheet = true;
            if (draftTimesheetName == null) {
              draftTimesheetName = ts['name'];
            }
          }
        }
      }

      setState(() {
        _totalTodayHours = totalHours;
        _todayTimeLogs = groupedTimesheets.reversed.toList(); // Reversed - newest first
        _hasActiveTimesheet = foundDraftTimesheet;
        _activeTimesheetName = draftTimesheetName;
        _isInitialDataLoaded = true; // داده‌ها کامل لود شدند
      });

      // Resume active timer if found
      if (foundActiveTimer && activeTimerFromTime != null && !_isTimerRunning) {
        _resumeTimer(
          fromTime: activeTimerFromTime,
          logIndex: activeTimerLogIndex,
          project: activeTimerProject,
          task: activeTimerTask,
        );
      }
    } catch (e) {
      debugPrint('Error checking timesheets: $e');
    }
  }

  void _resumeTimer({
    required String fromTime,
    required int logIndex,
    String? project,
    String? task,
  }) {
    try {
      // Parse from_time and calculate elapsed duration
      final startTime = DateTime.parse(fromTime);
      final now = DateTime.now();
      final elapsed = now.difference(startTime);

      if (elapsed.isNegative) return; // Invalid time

      // Set the stopwatch to the elapsed time
      _stopwatch.reset();
      // We can't set stopwatch directly, so we'll track the start time differently
      _timerStartTime = startTime;
      _useStartTimeForTimer = true;

      setState(() {
        _isTimerRunning = true;
        _currentTimeLogIndex = logIndex;
        _currentProject = project;
        _currentTask = task;
      });

      _stopwatch.start();
    } catch (e) {
      debugPrint('Error resuming timer: $e');
    }
  }

  // For tracking resumed timer
  DateTime? _timerStartTime;
  bool _useStartTimeForTimer = false;

  String _formatDuration(Duration duration) {
    final hours = duration.inHours.toString().padLeft(2, '0');
    final minutes = (duration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes.$seconds';
  }

  String _formatHours(double hours) {
    final duration = Duration(seconds: (hours * 3600).round());
    return _formatDuration(duration);
  }

  Future<void> _showTimerBottomSheet() async {
    // Check if we should reuse last timer settings (only for "شروع تایمر" button, not "شروع")
    // This means only when there's an active timesheet
    if (_hasActiveTimesheet) {
      final reuseSettings = await AppSettings.getReuseTimerSettings();

      if (reuseSettings) {
        // Load last timer settings
        final lastSettings = await AppSettings.getLastTimerSettings();
        final lastProject = lastSettings['project'];
        final lastTask = lastSettings['task'];
        final lastActivity = lastSettings['activityType'];

        // If we have valid last settings, use them directly without showing bottom sheet
        if (lastProject != null || lastActivity != null) {
          await _startTimer(
            project: lastProject,
            task: lastTask,
            activityType: lastActivity ?? (_activityTypes.isNotEmpty ? _activityTypes.first : 'Execution'),
          );
          return;
        }
      }
    }

    String? selectedProject;
    String? selectedTask;
    String selectedActivity = _activityTypes.isNotEmpty ? _activityTypes.first : 'Execution';

    // Load tasks when project selected
    Future<void> loadTasks(String project, StateSetter setSheetState) async {
      try {
        final tasks = await ErpNextApi.getTasks(
          widget.site!,
          widget.cookie!,
        );
        setSheetState(() {
          _tasks = tasks.where((t) => t['project'] == project).toList();
        });
      } catch (e) {
        debugPrint('Error loading tasks: $e');
      }
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDarkSheet = Theme.of(context).brightness == Brightness.dark;
        final sheetBgColor = isDarkSheet ? const Color(0xFF1E1E1E) : Colors.white;
        final textColor = isDarkSheet ? Colors.white : Colors.black87;
        final hintColor = isDarkSheet ? Colors.grey.shade400 : Colors.grey.shade600;

        return Directionality(
        textDirection: TextDirection.rtl,
        child: StatefulBuilder(
          builder: (context, setSheetState) => Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: sheetBgColor,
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
                        color: isDarkSheet ? Colors.grey.shade600 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'شروع تایمر جدید',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),

                  // Project dropdown
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'پروژه',
                      labelStyle: TextStyle(color: hintColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: isDarkSheet ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      prefixIcon: Icon(Icons.folder_outlined, color: hintColor),
                    ),
                    dropdownColor: sheetBgColor,
                    style: TextStyle(color: textColor),
                    value: selectedProject,
                    items: _projects.map((p) {
                      final name = p['name']?.toString() ?? '';
                      final projectName = p['project_name']?.toString() ?? name;
                      return DropdownMenuItem(
                        value: name,
                        child: Text(projectName, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setSheetState(() {
                        selectedProject = value;
                        selectedTask = null;
                        _tasks = [];
                      });
                      if (value != null) {
                        loadTasks(value, setSheetState);
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Task dropdown
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'تسک',
                      labelStyle: TextStyle(color: hintColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: isDarkSheet ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      prefixIcon: Icon(Icons.task_alt, color: hintColor),
                    ),
                    dropdownColor: sheetBgColor,
                    style: TextStyle(color: textColor),
                    value: selectedTask,
                    items: _tasks.map((t) {
                      final name = t['name']?.toString() ?? '';
                      final subject = t['subject']?.toString() ?? name;
                      return DropdownMenuItem(
                        value: name,
                        child: Text(subject, overflow: TextOverflow.ellipsis),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setSheetState(() {
                        selectedTask = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Activity type dropdown
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'نوع فعالیت',
                      labelStyle: TextStyle(color: hintColor),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: isDarkSheet ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      prefixIcon: Icon(Icons.category_outlined, color: hintColor),
                    ),
                    dropdownColor: sheetBgColor,
                    style: TextStyle(color: textColor),
                    value: selectedActivity,
                    items: _activityTypes.map((a) {
                      return DropdownMenuItem(
                        value: a,
                        child: Text(a),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setSheetState(() {
                        selectedActivity = value ?? selectedActivity;
                      });
                    },
                  ),
                  const SizedBox(height: 24),

                  // Start button
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await _startTimer(
                        project: selectedProject,
                        task: selectedTask,
                        activityType: selectedActivity,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text('شروع', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      );
      },
    );
  }

  Future<void> _startTimer({
    String? project,
    String? task,
    String? activityType,
  }) async {
    if (_employeeId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا: کارمند یافت نشد')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      Map<String, dynamic>? result;

      if (_hasActiveTimesheet && _activeTimesheetName != null) {
        // Add new time log to existing timesheet
        result = await ErpNextApi.addTimeLog(
          widget.site!,
          widget.cookie!,
          _activeTimesheetName!,
          project: project,
          task: task,
          activityType: activityType,
        );
        if (result != null) {
          final timeLogs = result['time_logs'] as List?;
          _currentTimeLogIndex = (timeLogs?.length ?? 1) - 1;
        }
      } else {
        // Create new timesheet
        result = await ErpNextApi.createTimesheet(
          widget.site!,
          widget.cookie!,
          employee: _employeeId!,
          project: project,
          task: task,
          activityType: activityType,
        );
        if (result != null) {
          _activeTimesheetName = result['name'];
          _currentTimeLogIndex = 0;
          _hasActiveTimesheet = true;
        }
      }

      if (result != null) {
        _currentProject = project;
        _currentTask = task;
        _stopwatch.reset();
        _stopwatch.start();
        _useStartTimeForTimer = false;
        _timerStartTime = null;
        setState(() {
          _isTimerRunning = true;
          _isLoading = false;
        });

        // Save timer settings for reuse
        await AppSettings.saveLastTimerSettings(
          project: project,
          task: task,
          activityType: activityType,
        );

        // Update notification to show timer started
        if (TimerNotificationService.isRunning) {
          await TimerNotificationService.updateTimer(
            totalHoursBeforeTimer: _totalTodayHours,
            isTimerRunning: true,
            newStartTime: DateTime.now(),
          );
        }

        // Reload time logs list
        await _checkActiveTimesheet();
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ایجاد تایمر: $e')),
        );
      }
    }
  }

  Future<void> _stopTimer() async {
    if (!_isTimerRunning || _activeTimesheetName == null) return;

    _stopwatch.stop();

    // Calculate hours based on the correct elapsed time
    double hours;
    if (_useStartTimeForTimer && _timerStartTime != null) {
      final elapsed = DateTime.now().difference(_timerStartTime!);
      hours = elapsed.inSeconds / 3600.0;
    } else {
      hours = _stopwatch.elapsed.inSeconds / 3600.0;
    }

    setState(() => _isLoading = true);

    try {
      await ErpNextApi.completeTimeLog(
        widget.site!,
        widget.cookie!,
        _activeTimesheetName!,
        _currentTimeLogIndex,
        hours,
      );

      final newTotalHours = _totalTodayHours + hours;

      setState(() {
        _isTimerRunning = false;
        _totalTodayHours = newTotalHours;
        _isLoading = false;
        _useStartTimeForTimer = false;
        _timerStartTime = null;
      });

      // Update notification to show timer stopped
      if (TimerNotificationService.isRunning) {
        await TimerNotificationService.updateTimer(
          totalHoursBeforeTimer: newTotalHours,
          isTimerRunning: false,
        );
      }

      // Reload time logs list
      await _checkActiveTimesheet();
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ذخیره تایمر: $e')),
        );
      }
    }
  }

  Future<void> _submitTimesheet() async {
    // First stop timer if running
    if (_isTimerRunning) {
      await _stopTimer();
    }

    // Find the draft timesheet to submit
    String? timesheetToSubmit = _activeTimesheetName;

    // If no active timesheet, find a draft one from today's timesheets
    if (timesheetToSubmit == null) {
      for (var ts in _todayTimeLogs) {
        final docstatus = ts['docstatus'] ?? 0;
        if (docstatus == 0) {
          timesheetToSubmit = ts['name']?.toString();
          break;
        }
      }
    }

    if (timesheetToSubmit == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تایم‌شیت پیش‌نویسی برای ثبت وجود ندارد')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final success = await ErpNextApi.submitTimesheet(
        widget.site!,
        widget.cookie!,
        timesheetToSubmit,
      );

      if (success) {
        setState(() {
          _hasActiveTimesheet = false;
          _activeTimesheetName = null;
          _currentTimeLogIndex = -1;
          _stopwatch.reset();
          _isLoading = false;
        });

        // Stop notification since no active timesheet
        if (TimerNotificationService.isRunning) {
          TimerNotificationService.stopTimer();
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تایم‌شیت با موفقیت ثبت شد')),
          );
        }
        // Refresh the timesheet list
        await _checkActiveTimesheet();
      } else {
        setState(() => _isLoading = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('خطا در ثبت تایم‌شیت')),
          );
        }
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در ثبت تایم‌شیت: $e')),
        );
      }
    }
  }

  Widget _buildSkeletonLoader(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;
    final highlightColor = isDark ? Colors.grey.shade700 : Colors.grey.shade100;
    final backgroundColor = isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.grey.shade50;

    return Container(
      color: backgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            // Top half - Timer skeleton
            Expanded(
              flex: 1,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Main timer skeleton
                    _buildShimmerBox(width: 250, height: 60, baseColor: baseColor, highlightColor: highlightColor),
                    const SizedBox(height: 16),
                    // Secondary timer skeleton
                    _buildShimmerBox(width: 120, height: 24, baseColor: baseColor, highlightColor: highlightColor),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            // Bottom half - List skeleton
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    // Timesheet header skeleton
                    _buildShimmerBox(width: double.infinity, height: 40, baseColor: baseColor, highlightColor: highlightColor, borderRadius: 8),
                    const SizedBox(height: 8),
                    // Time logs skeleton
                    Expanded(
                      child: ListView.builder(
                        itemCount: 3,
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _buildShimmerBox(
                              width: double.infinity,
                              height: 60,
                              baseColor: baseColor,
                              highlightColor: highlightColor,
                              borderRadius: 8,
                            ),
                          );
                        },
                      ),
                    ),
                    // Buttons skeleton
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildShimmerBox(
                              width: double.infinity,
                              height: 56,
                              baseColor: baseColor,
                              highlightColor: highlightColor,
                              borderRadius: 28,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildShimmerBox(
                              width: double.infinity,
                              height: 56,
                              baseColor: baseColor,
                              highlightColor: highlightColor,
                              borderRadius: 28,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 25),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerBox({
    required double width,
    required double height,
    required Color baseColor,
    required Color highlightColor,
    double borderRadius = 4,
  }) {
    return _ShimmerWidget(
      width: width,
      height: height,
      baseColor: baseColor,
      highlightColor: highlightColor,
      borderRadius: borderRadius,
    );
  }

  @override
  Widget build(BuildContext context) {
    // نمایش skeleton تا وقتی داده‌ها کامل لود نشوند
    if (!_isInitialDataLoaded && _errorMessage == null) {
      return _buildSkeletonLoader(context);
    }

    if (_errorMessage != null && _employeeId == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.orange),
              const SizedBox(height: 16),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loadInitialData,
                icon: const Icon(Icons.refresh),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    Duration currentElapsed;
    if (_isTimerRunning) {
      if (_useStartTimeForTimer && _timerStartTime != null) {
        // Use server start time for accurate elapsed calculation
        currentElapsed = DateTime.now().difference(_timerStartTime!);
      } else {
        currentElapsed = _stopwatch.elapsed;
      }
    } else {
      currentElapsed = Duration.zero;
    }

    final totalDuration = Duration(seconds: (_totalTodayHours * 3600).round()) +
        (_isTimerRunning ? currentElapsed : Duration.zero);

    final primaryColor = Theme.of(context).primaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.grey.shade50;
    final textColor = isDark ? Colors.white : Colors.grey.shade800;
    final subtitleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade500;

    return Container(
      color: backgroundColor,
      child: SafeArea(
        child: Column(
          children: [
            // Top half - Timer display centered
            Expanded(
              flex: 1,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Main timer display (total today)
                    Text(
                      _formatDuration(totalDuration),
                      style: TextStyle(
                        color: textColor,
                        fontSize: 56,
                        fontWeight: FontWeight.w300,
                        fontFamily: 'monospace',
                        letterSpacing: 4,
                      ),
                    ),

                    // Current timer (if running) - smaller below main timer
                    const SizedBox(height: 8),
                    Text(
                      _isTimerRunning ? _formatDuration(currentElapsed) : '00:00.00',
                      style: TextStyle(
                        color: _isTimerRunning ? primaryColor : subtitleColor,
                        fontSize: 20,
                        fontFamily: 'monospace',
                      ),
                    ),

                    // Current project/task info
                    if (_isTimerRunning && (_currentProject != null || _currentTask != null)) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _currentProject ?? _currentTask ?? '',
                          style: TextStyle(color: primaryColor, fontSize: 13),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Bottom half - Time logs list
            Expanded(
              flex: 2,
              child: _todayTimeLogs.isEmpty
                  ? RefreshIndicator(
                      onRefresh: _checkActiveTimesheet,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: MediaQuery.of(context).size.height * 0.4,
                          child: Center(
                            child: Text(
                              'هنوز تایمی ثبت نشده',
                              style: TextStyle(color: subtitleColor),
                            ),
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _checkActiveTimesheet,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      itemCount: _todayTimeLogs.length,
                      itemBuilder: (context, tsIndex) {
                        final timesheet = _todayTimeLogs[tsIndex];
                        final tsName = timesheet['name']?.toString() ?? '';
                        final docstatus = timesheet['docstatus'] ?? 0;
                        final status = docstatus == 0 ? 'Draft' : (docstatus == 1 ? 'Submitted' : 'Cancelled');
                        final statusColor = docstatus == 0 ? Colors.orange : (docstatus == 1 ? Colors.green : Colors.grey);
                        final timeLogs = (timesheet['time_logs'] as List?)?.cast<Map<String, dynamic>>() ?? [];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          elevation: 1,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          child: Column(
                            children: [
                              // Timesheet header row
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        tsName,
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: isDark ? Colors.grey.shade200 : Colors.grey.shade800,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: statusColor.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Time logs header
                              if (timeLogs.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'از زمان',
                                          style: TextStyle(
                                            color: subtitleColor,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'مدت',
                                          style: TextStyle(
                                            color: subtitleColor,
                                            fontSize: 11,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'نوع فعالیت',
                                          style: TextStyle(
                                            color: subtitleColor,
                                            fontSize: 11,
                                          ),
                                          textAlign: TextAlign.left,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              // Time logs rows (reversed - newest first)
                              ...timeLogs.reversed.toList().asMap().entries.map((entry) {
                                final log = entry.value;
                                final hours = (log['hours'] as num?)?.toDouble() ?? 0.0;
                                final fromTime = log['from_time']?.toString() ?? '';
                                final activityType = log['activity_type']?.toString() ?? '';

                                // Extract only the time part (HH:mm) from from_time
                                String startTime = '';
                                if (fromTime.isNotEmpty) {
                                  try {
                                    final dt = DateTime.parse(fromTime);
                                    startTime = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                                  } catch (_) {
                                    // If parsing fails, try to extract time manually
                                    final parts = fromTime.split(' ');
                                    if (parts.length > 1) {
                                      final timeParts = parts[1].split(':');
                                      if (timeParts.length >= 2) {
                                        startTime = '${timeParts[0]}:${timeParts[1]}';
                                      }
                                    }
                                  }
                                }

                                return Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          startTime,
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontSize: 13,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          _formatHours(hours),
                                          style: TextStyle(
                                            color: primaryColor,
                                            fontSize: 13,
                                            fontFamily: 'monospace',
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          activityType,
                                          style: TextStyle(
                                            color: subtitleColor,
                                            fontSize: 12,
                                          ),
                                          textAlign: TextAlign.left,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),

                              const SizedBox(height: 8),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
            ),

            // Buttons at bottom
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.all(20),
                child: CircularProgressIndicator(color: primaryColor),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    // Left button - شروع (primary action)
                    _buildActionButton(
                      label: _hasActiveTimesheet ? 'ثبت' : 'شروع',
                      color: primaryColor,
                      textColor: Colors.white,
                      onPressed: _hasActiveTimesheet
                          ? _submitTimesheet
                          : _showTimerBottomSheet,
                    ),

                    // Right button - شروع تایمر/کامل (secondary action)
                    _buildActionButton(
                      label: _isTimerRunning ? 'کامل' : 'شروع تایمر',
                      color: _hasActiveTimesheet ? Colors.grey.shade700 : Colors.grey.shade300,
                      textColor: _hasActiveTimesheet ? Colors.white : Colors.grey.shade500,
                      onPressed: _hasActiveTimesheet
                          ? (_isTimerRunning ? _stopTimer : _showTimerBottomSheet)
                          : null,
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required Color color,
    required Color textColor,
    VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: 140,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          disabledBackgroundColor: Colors.grey.shade300,
          disabledForegroundColor: Colors.grey.shade500,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
          elevation: onPressed != null ? 2 : 0,
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}

// تب «تسک ها»
class _TasksPage extends StatefulWidget {
  final String? site;
  final String? cookie;

  const _TasksPage({this.site, this.cookie});

  @override
  State<_TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<_TasksPage> {
  // Status options with Persian labels
  final List<Map<String, String>> _statusOptions = [
    {'value': 'All', 'label': 'همه'},
    {'value': 'Open', 'label': 'باز'},
    {'value': 'Working', 'label': 'در حال انجام'},
    {'value': 'Pending Review', 'label': 'در انتظار بررسی'},
    {'value': 'Completed', 'label': 'تکمیل شده'},
    {'value': 'Cancelled', 'label': 'لغو شده'},
  ];

  String _selectedStatus = 'All';
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadTasks();
  }

  Future<List<Map<String, dynamic>>> _loadTasks() async {
    if (widget.site == null || widget.site!.isEmpty || widget.cookie == null || widget.cookie!.isEmpty) {
      throw Exception('اطلاعات سشن (site/cookie) در دسترس نیست.');
    }
    return ErpNextApi.getTasks(widget.site!, widget.cookie!, status: _selectedStatus == 'All' ? null : _selectedStatus);
  }

  void _onStatusChanged(String newStatus) {
    setState(() {
      _selectedStatus = newStatus;
      _future = _loadTasks();
    });
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return Colors.blue;
      case 'working':
        return Colors.orange;
      case 'pending review':
        return Colors.purple;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.blueGrey;
    }
  }

  Future<void> _refreshTasks() async {
    setState(() {
      _future = _loadTasks();
    });
    await _future;
  }

  void _showAddTaskBottomSheet(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final subjectController = TextEditingController();
    final descriptionController = TextEditingController();
    final expectedTimeController = TextEditingController();
    String? selectedProject;
    String selectedStatus = 'Open';
    String selectedPriority = 'Medium';
    DateTime? expectedStartDate;
    DateTime? expectedEndDate;

    List<Map<String, dynamic>> projects = [];
    bool isLoadingProjects = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Load projects on first build
            if (isLoadingProjects) {
              ErpNextApi.getProjects(widget.site!, widget.cookie!).then((loadedProjects) {
                setModalState(() {
                  projects = loadedProjects;
                  isLoadingProjects = false;
                });
              }).catchError((e) {
                setModalState(() {
                  isLoadingProjects = false;
                });
              });
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                  left: 16,
                  right: 16,
                  top: 16,
                ),
                child: SingleChildScrollView(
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
                            color: Colors.grey.shade400,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Title
                      Text(
                        'افزودن تسک جدید',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      // Subject field
                      TextField(
                        controller: subjectController,
                        decoration: InputDecoration(
                          labelText: 'عنوان تسک *',
                          prefixIcon: const Icon(Icons.title),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Project dropdown
                      DropdownButtonFormField<String>(
                        value: selectedProject,
                        decoration: InputDecoration(
                          labelText: 'پروژه',
                          prefixIcon: const Icon(Icons.folder_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        dropdownColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                        items: isLoadingProjects
                            ? [const DropdownMenuItem(value: null, child: Text('در حال بارگذاری...'))]
                            : [
                                const DropdownMenuItem(value: null, child: Text('بدون پروژه')),
                                ...projects.map((p) => DropdownMenuItem(
                                  value: p['name']?.toString(),
                                  child: Text(
                                    p['project_name']?.toString() ?? p['name']?.toString() ?? '',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                )),
                              ],
                        onChanged: (value) {
                          setModalState(() {
                            selectedProject = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      // Status and Priority row
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: selectedStatus,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'وضعیت',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              dropdownColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                              items: const [
                                DropdownMenuItem(value: 'Open', child: Text('باز')),
                                DropdownMenuItem(value: 'Working', child: Text('در حال انجام')),
                                DropdownMenuItem(value: 'Pending Review', child: Text('در انتظار بررسی')),
                                DropdownMenuItem(value: 'Completed', child: Text('تکمیل شده')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setModalState(() {
                                    selectedStatus = value;
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: selectedPriority,
                              isExpanded: true,
                              decoration: InputDecoration(
                                labelText: 'اولویت',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                              ),
                              dropdownColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                              items: const [
                                DropdownMenuItem(value: 'Low', child: Text('کم')),
                                DropdownMenuItem(value: 'Medium', child: Text('متوسط')),
                                DropdownMenuItem(value: 'High', child: Text('بالا')),
                                DropdownMenuItem(value: 'Urgent', child: Text('فوری')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setModalState(() {
                                    selectedPriority = value;
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Expected Start Date and Expected End Date row
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                DateTime? picked;
                                if (DateSettings.isJalali) {
                                  // Use Persian date picker
                                  final jalaliNow = Jalali.now();
                                  final initialJalali = expectedStartDate != null
                                      ? Jalali.fromDateTime(expectedStartDate!)
                                      : jalaliNow;
                                  final lastJalali = expectedEndDate != null
                                      ? Jalali.fromDateTime(expectedEndDate!)
                                      : Jalali(1450, 12, 29);
                                  final pickedJalali = await showPersianDatePicker(
                                    context: context,
                                    initialDate: initialJalali,
                                    firstDate: Jalali(1390, 1, 1),
                                    lastDate: lastJalali,
                                  );
                                  if (pickedJalali != null) {
                                    picked = pickedJalali.toDateTime();
                                  }
                                } else {
                                  // Use Gregorian date picker
                                  picked = await showDatePicker(
                                    context: context,
                                    initialDate: expectedStartDate ?? DateTime.now(),
                                    firstDate: DateTime(2020),
                                    lastDate: expectedEndDate ?? DateTime(2100),
                                  );
                                }
                                if (picked != null) {
                                  setModalState(() {
                                    expectedStartDate = picked;
                                  });
                                }
                              },
                              child: AbsorbPointer(
                                child: TextFormField(
                                  decoration: InputDecoration(
                                    labelText: 'تاریخ شروع پیش‌بینی',
                                    prefixIcon: const Icon(Icons.calendar_today),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  ),
                                  controller: TextEditingController(
                                    text: expectedStartDate != null
                                        ? DateSettings.formatDate(expectedStartDate!)
                                        : '',
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: () async {
                                DateTime? picked;
                                if (DateSettings.isJalali) {
                                  // Use Persian date picker
                                  final jalaliNow = Jalali.now();
                                  final initialJalali = expectedEndDate != null
                                      ? Jalali.fromDateTime(expectedEndDate!)
                                      : (expectedStartDate != null ? Jalali.fromDateTime(expectedStartDate!) : jalaliNow);
                                  final firstJalali = expectedStartDate != null
                                      ? Jalali.fromDateTime(expectedStartDate!)
                                      : Jalali(1390, 1, 1);
                                  final pickedJalali = await showPersianDatePicker(
                                    context: context,
                                    initialDate: initialJalali,
                                    firstDate: firstJalali,
                                    lastDate: Jalali(1450, 12, 29),
                                    holidayConfig: const PersianHolidayConfig(
                                        weekendDays: {7}
                                    ),
                                  );
                                  if (pickedJalali != null) {
                                    picked = pickedJalali.toDateTime();
                                  }
                                } else {
                                  // Use Gregorian date picker
                                  picked = await showDatePicker(
                                    context: context,
                                    initialDate: expectedEndDate ?? (expectedStartDate ?? DateTime.now()),
                                    firstDate: expectedStartDate ?? DateTime(2020),
                                    lastDate: DateTime(2100),
                                  );
                                }
                                if (picked != null) {
                                  setModalState(() {
                                    expectedEndDate = picked;
                                  });
                                }
                              },
                              child: AbsorbPointer(
                                child: TextFormField(
                                  decoration: InputDecoration(
                                    labelText: 'تاریخ پایان پیش‌بینی',
                                    prefixIcon: const Icon(Icons.calendar_today),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                                  ),
                                  controller: TextEditingController(
                                    text: expectedEndDate != null
                                        ? DateSettings.formatDate(expectedEndDate!)
                                        : '',
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Expected Time field
                      TextField(
                        controller: expectedTimeController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'زمان پیش‌بینی (ساعت)',
                          prefixIcon: const Icon(Icons.timer_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          hintText: 'مثال: 2.5',
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Description field
                      TextField(
                        controller: descriptionController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'توضیحات',
                          prefixIcon: const Padding(
                            padding: EdgeInsets.only(bottom: 48),
                            child: Icon(Icons.description_outlined),
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Submit button
                      SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () async {
                            if (subjectController.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('لطفاً عنوان تسک را وارد کنید')),
                              );
                              return;
                            }

                            // Parse expected time
                            double? expectedTime;
                            if (expectedTimeController.text.trim().isNotEmpty) {
                              expectedTime = double.tryParse(expectedTimeController.text.trim());
                            }

                            // Format dates
                            String? expStartDateStr;
                            String? expEndDateStr;
                            if (expectedStartDate != null) {
                              expStartDateStr = '${expectedStartDate!.year}-${expectedStartDate!.month.toString().padLeft(2, '0')}-${expectedStartDate!.day.toString().padLeft(2, '0')}';
                            }
                            if (expectedEndDate != null) {
                              expEndDateStr = '${expectedEndDate!.year}-${expectedEndDate!.month.toString().padLeft(2, '0')}-${expectedEndDate!.day.toString().padLeft(2, '0')}';
                            }

                            try {
                              await ErpNextApi.createTask(
                                widget.site!,
                                widget.cookie!,
                                subject: subjectController.text.trim(),
                                project: selectedProject,
                                status: selectedStatus,
                                priority: selectedPriority,
                                description: descriptionController.text.trim().isNotEmpty
                                    ? descriptionController.text.trim()
                                    : null,
                                expectedStartDate: expStartDateStr,
                                expectedEndDate: expEndDateStr,
                                expectedTime: expectedTime,
                              );

                              if (context.mounted) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('تسک با موفقیت ایجاد شد'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                // Refresh tasks list
                                _refreshTasks();
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('خطا: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ایجاد تسک',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTaskBottomSheet(context),
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: Column(
        children: [
          // Filter section with nice styling - theme aware
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.grey.shade100,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statusOptions.map((option) {
                  final isSelected = _selectedStatus == option['value'];
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(
                        option['label']!,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white70 : Colors.black87),
                          fontSize: 13,
                        ),
                      ),
                      selectedColor: Colors.blue,
                      backgroundColor: isDark ? const Color(0xFF2C2C2C) : Colors.white,
                      checkmarkColor: Colors.white,
                      elevation: isSelected ? 2 : 0,
                      pressElevation: 2,
                      side: BorderSide(
                        color: isSelected
                            ? Colors.blue
                            : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
                      ),
                      onSelected: (_) => _onStatusChanged(option['value']!),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          // Tasks list with pull to refresh
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshTasks,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: FutureBuilder<List<Map<String, dynamic>>>(
                  future: _future,
                  builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 12),
                        Text(
                          'خطا در دریافت تسک‌ها',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red.shade700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${snapshot.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            setState(() {
                              _future = _loadTasks();
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  );
                }
                final tasks = snapshot.data ?? <Map<String, dynamic>>[];

                // Log tasks for debugging
                debugPrint('=== Tasks received: ${tasks.length} ===');
                for (var i = 0; i < tasks.length; i++) {
                  debugPrint('Task $i: ${tasks[i]}');
                }
                debugPrint('=== End of tasks ===');

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.task_alt, size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 12),
                        const Text('هیچ تسکی یافت نشد.', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final t = tasks[index];
                    final name = t['name']?.toString() ?? '';
                    final subject = t['subject']?.toString() ?? '';
                    final status = t['status']?.toString() ?? '';
                    final project = t['project']?.toString() ?? '';

                    // Use subject as title, fallback to name if subject is empty
                    final displayTitle = subject.isNotEmpty ? subject : name;

                    return Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => TaskDetailScreen(
                              site: widget.site!,
                              cookie: widget.cookie!,
                              name: name,
                            ),
                          ));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayTitle,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                      textAlign: TextAlign.right,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  // Only show status badge if status is not empty
                                  if (status.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(status).withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        status,
                                        style: TextStyle(
                                          color: _getStatusColor(status),
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (project.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Icon(Icons.folder_outlined, size: 14, color: Colors.grey.shade600),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        project,
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(Icons.tag, size: 12, color: Colors.grey.shade400),
                                  const SizedBox(width: 4),
                                  Text(
                                    name,
                                    style: TextStyle(fontSize: 10, color: Colors.grey.shade400),
                                  ),
                                  const Spacer(),
                                  Icon(Icons.arrow_back_ios, size: 14, color: Colors.grey.shade400),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          ),
        ),
        ],
      ),
    );
  }
}

// تب «گزارش»
class _ReportsPage extends StatelessWidget {
  const _ReportsPage();
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('گزارش'));
  }
}

// Shimmer Widget for skeleton loading
class _ShimmerWidget extends StatefulWidget {
  final double width;
  final double height;
  final Color baseColor;
  final Color highlightColor;
  final double borderRadius;

  const _ShimmerWidget({
    required this.width,
    required this.height,
    required this.baseColor,
    required this.highlightColor,
    this.borderRadius = 4,
  });

  @override
  State<_ShimmerWidget> createState() => _ShimmerWidgetState();
}

class _ShimmerWidgetState extends State<_ShimmerWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      child: null,
      builder: (context, child) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                widget.baseColor,
                widget.highlightColor,
                widget.baseColor,
              ],
              stops: [
                (_animation.value - 0.3).clamp(0.0, 1.0),
                _animation.value.clamp(0.0, 1.0),
                (_animation.value + 0.3).clamp(0.0, 1.0),
              ],
            ),
          ),
        );
      },
    );
  }
}

