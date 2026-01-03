import 'package:flutter_foreground_task/flutter_foreground_task.dart';

// The callback function should always be a top-level function.
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(TimerTaskHandler());
}

class TimerTaskHandler extends TaskHandler {
  DateTime? _startTime;
  double _totalHoursBeforeTimer = 0.0;
  bool _isTimerRunning = true;
  int? _frozenTotalSeconds; // زمان ثابت شده وقتی تایمر متوقف است

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await _loadData();
    _updateNotification();
  }

  Future<void> _loadData() async {
    // Get start time
    final startTimeData = await FlutterForegroundTask.getData<String>(key: 'startTime');
    if (startTimeData != null) {
      _startTime = DateTime.tryParse(startTimeData);
    }
    _startTime ??= DateTime.now();

    // Get total hours before this timer started
    final totalHoursData = await FlutterForegroundTask.getData<String>(key: 'totalHours');
    if (totalHoursData != null) {
      _totalHoursBeforeTimer = double.tryParse(totalHoursData) ?? 0.0;
    }

    // Get timer running state
    final isRunningData = await FlutterForegroundTask.getData<String>(key: 'isTimerRunning');
    _isTimerRunning = isRunningData == 'true';

    // Get frozen total seconds (when timer is stopped)
    final frozenData = await FlutterForegroundTask.getData<String>(key: 'frozenTotalSeconds');
    if (frozenData != null) {
      _frozenTotalSeconds = int.tryParse(frozenData);
    }
  }

  void _updateNotification() {
    int totalSeconds;

    if (_isTimerRunning && _startTime != null) {
      // تایمر فعال است - زمان سپری‌شده را محاسبه کن
      final currentElapsed = DateTime.now().difference(_startTime!);
      totalSeconds = (_totalHoursBeforeTimer * 3600).round() + currentElapsed.inSeconds;
    } else if (_frozenTotalSeconds != null) {
      // تایمر متوقف است - زمان ثابت شده را نمایش بده
      totalSeconds = _frozenTotalSeconds!;
    } else {
      // fallback
      totalSeconds = (_totalHoursBeforeTimer * 3600).round();
    }

    final totalDuration = Duration(seconds: totalSeconds);

    final hours = totalDuration.inHours.toString().padLeft(2, '0');
    final minutes = (totalDuration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (totalDuration.inSeconds % 60).toString().padLeft(2, '0');
    final timeString = '$hours:$minutes:$seconds';

    FlutterForegroundTask.updateService(
      notificationTitle: timeString,
      notificationText: _isTimerRunning ? 'تایمر فعال' : 'تایمر متوقف',
    );

    // Send data to main
    FlutterForegroundTask.sendDataToMain({
      'timeString': timeString,
      'totalSeconds': totalSeconds,
    });
  }

  Future<void> _stopTimerLocally() async {
    if (!_isTimerRunning) return;

    // محاسبه و ذخیره زمان کل تا این لحظه
    if (_startTime != null) {
      final currentElapsed = DateTime.now().difference(_startTime!);
      _frozenTotalSeconds = (_totalHoursBeforeTimer * 3600).round() + currentElapsed.inSeconds;
      await FlutterForegroundTask.saveData(key: 'frozenTotalSeconds', value: _frozenTotalSeconds.toString());
    }

    _isTimerRunning = false;
    await FlutterForegroundTask.saveData(key: 'isTimerRunning', value: 'false');

    // آپدیت دکمه‌ها
    await FlutterForegroundTask.updateService(
      notificationText: 'تایمر متوقف',
      notificationButtons: [
        const NotificationButton(id: 'start_timer', text: 'شروع تایمر'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ],
    );

    _updateNotification();
  }

  Future<void> _startTimerLocally() async {
    if (_isTimerRunning) return;

    // اگر زمان ثابت شده داریم، آن را به totalHours تبدیل کن
    if (_frozenTotalSeconds != null) {
      _totalHoursBeforeTimer = _frozenTotalSeconds! / 3600.0;
      await FlutterForegroundTask.saveData(key: 'totalHours', value: _totalHoursBeforeTimer.toString());
    }

    // زمان شروع جدید
    _startTime = DateTime.now();
    _isTimerRunning = true;
    _frozenTotalSeconds = null;

    await FlutterForegroundTask.saveData(key: 'startTime', value: _startTime!.toIso8601String());
    await FlutterForegroundTask.saveData(key: 'isTimerRunning', value: 'true');
    await FlutterForegroundTask.saveData(key: 'frozenTotalSeconds', value: '');

    // آپدیت دکمه‌ها
    await FlutterForegroundTask.updateService(
      notificationText: 'تایمر فعال',
      notificationButtons: [
        const NotificationButton(id: 'complete', text: 'کامل'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ],
    );

    _updateNotification();
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Reload data to get updated values
    _loadData().then((_) => _updateNotification());
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    // Cleanup
  }

  @override
  void onReceiveData(Object data) {
    // Handle data from main
  }

  @override
  void onNotificationButtonPressed(String id) {
    // واکنش مستقیم به دکمه‌ها
    switch (id) {
      case 'complete':
        _stopTimerLocally();
        break;
      case 'start_timer':
        _startTimerLocally();
        break;
    }

    // همچنین به اپ اصلی هم اطلاع بده
    FlutterForegroundTask.sendDataToMain({'action': id});
  }

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp();
  }

  @override
  void onNotificationDismissed() {
    // Notification was dismissed
  }
}

class TimerNotificationService {
  static bool _isRunning = false;
  static Function(Map<String, dynamic>)? _onDataReceived;

  static bool get isRunning => _isRunning;

  static void _dataCallback(Object data) {
    if (data is Map<String, dynamic>) {
      _onDataReceived?.call(data);
    } else if (data is Map) {
      _onDataReceived?.call(Map<String, dynamic>.from(data));
    }
  }

  static Future<void> init() async {
    // Initialize communication port
    FlutterForegroundTask.initCommunicationPort();

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'hrms_timer_channel',
        channelName: 'تایمر HRMS',
        channelDescription: 'نمایش تایمر فعال',
        channelImportance: NotificationChannelImportance.HIGH,
        priority: NotificationPriority.HIGH,
        enableVibration: false,
        playSound: false,
        visibility: NotificationVisibility.VISIBILITY_PUBLIC,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(1000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: true,
      ),
    );
  }

  static Future<bool> startTimer({
    required DateTime startTime,
    required double totalHoursBeforeTimer,
    required bool hasActiveTimesheet,
    required bool isTimerRunning,
    Function(Map<String, dynamic>)? onDataReceived,
  }) async {
    if (!hasActiveTimesheet) return false;

    _onDataReceived = onDataReceived;

    // Save data for the task handler
    await FlutterForegroundTask.saveData(key: 'startTime', value: startTime.toIso8601String());
    await FlutterForegroundTask.saveData(key: 'totalHours', value: totalHoursBeforeTimer.toString());
    await FlutterForegroundTask.saveData(key: 'isTimerRunning', value: isTimerRunning.toString());

    // Request permissions
    final notificationPermission = await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }

    // Calculate initial time display
    Duration currentElapsed = Duration.zero;
    if (isTimerRunning) {
      currentElapsed = DateTime.now().difference(startTime);
    }
    final totalSeconds = (totalHoursBeforeTimer * 3600).round() + currentElapsed.inSeconds;
    final totalDuration = Duration(seconds: totalSeconds);
    final hours = totalDuration.inHours.toString().padLeft(2, '0');
    final minutes = (totalDuration.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (totalDuration.inSeconds % 60).toString().padLeft(2, '0');
    final timeString = '$hours:$minutes:$seconds';

    // Configure buttons based on timer state
    List<NotificationButton> buttons = [];
    if (isTimerRunning) {
      buttons = [
        const NotificationButton(id: 'complete', text: 'کامل'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ];
    } else {
      buttons = [
        const NotificationButton(id: 'start_timer', text: 'شروع تایمر'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ];
    }

    // Start foreground service
    final result = await FlutterForegroundTask.startService(
      notificationTitle: timeString,
      notificationText: isTimerRunning ? 'تایمر فعال' : 'تایمر متوقف',
      notificationButtons: buttons,
      callback: startCallback,
    );

    _isRunning = true;
    _initReceivePort();

    return true;
  }

  static void _initReceivePort() {
    FlutterForegroundTask.addTaskDataCallback(_dataCallback);
  }

  static Future<bool> updateTimer({
    required double totalHoursBeforeTimer,
    required bool isTimerRunning,
    DateTime? newStartTime,
  }) async {
    await FlutterForegroundTask.saveData(key: 'totalHours', value: totalHoursBeforeTimer.toString());
    await FlutterForegroundTask.saveData(key: 'isTimerRunning', value: isTimerRunning.toString());

    // Update start time if provided (for new timer start)
    if (newStartTime != null) {
      await FlutterForegroundTask.saveData(key: 'startTime', value: newStartTime.toIso8601String());
    }

    // Update buttons
    List<NotificationButton> buttons = [];
    if (isTimerRunning) {
      buttons = [
        const NotificationButton(id: 'complete', text: 'کامل'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ];
    } else {
      buttons = [
        const NotificationButton(id: 'start_timer', text: 'شروع تایمر'),
        const NotificationButton(id: 'submit', text: 'ثبت'),
      ];
    }

    await FlutterForegroundTask.updateService(
      notificationButtons: buttons,
    );
    return true;
  }

  static Future<bool> stopTimer() async {
    _isRunning = false;
    FlutterForegroundTask.removeTaskDataCallback(_dataCallback);
    _onDataReceived = null;
    await FlutterForegroundTask.stopService();
    return true;
  }
}

