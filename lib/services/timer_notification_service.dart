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

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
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

    // Initial update
    _updateNotification();
  }

  void _updateNotification() {
    if (_startTime == null) return;

    // Calculate current timer elapsed
    Duration currentElapsed = Duration.zero;
    if (_isTimerRunning) {
      currentElapsed = DateTime.now().difference(_startTime!);
    }

    // Calculate total today (previous hours + current timer)
    final totalSeconds = (_totalHoursBeforeTimer * 3600).round() + currentElapsed.inSeconds;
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

  @override
  void onRepeatEvent(DateTime timestamp) {
    _updateNotification();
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
    // Send button action to main app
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
  }) async {
    await FlutterForegroundTask.saveData(key: 'totalHours', value: totalHoursBeforeTimer.toString());
    await FlutterForegroundTask.saveData(key: 'isTimerRunning', value: isTimerRunning.toString());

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

