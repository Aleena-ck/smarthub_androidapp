// lib/services/local/notification_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    
    // Initialize timezone data
    tz.initializeTimeZones();
    
    // Set local timezone
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    } catch (e) {
      debugPrint('Timezone error: $e, falling back to UTC');
      tz.setLocalLocation(tz.UTC);
    }
    
    // Create notification channel (required for Android 8.0+)
    const AndroidInitializationSettings androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    
    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    
    await _plugin.initialize(settings, onDidReceiveNotificationResponse: _onNotificationTap);
    
    // Create notification channel
    await _createNotificationChannels();
    
    _initialized = true;
  }
  
  // ✅ Create notification channels (Android 8.0+)
  Future<void> _createNotificationChannels() async {
    const androidChannel = AndroidNotificationChannel(
      'smart_hub_channel',
      'SmartHub Notifications',
      description: 'Task reminders and productivity alerts',
      importance: Importance.high,
      playSound: true,
    );
    
    const scheduledChannel = AndroidNotificationChannel(
      'scheduled_reminders',
      'Scheduled Reminders',
      description: 'Scheduled task reminders',
      importance: Importance.high,
      playSound: true,
    );
    
    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(androidChannel);
    
    await _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(scheduledChannel);
  }
  
  // ✅ Handle notification tap
  void _onNotificationTap(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    // You can navigate to specific screens based on payload
  }
  
  // ✅ Request notification permissions for Android 13+
  Future<bool> requestPermissions() async {
    if (!_initialized) await initialize();
    
    // For Android 13+, this will show the permission dialog
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      final result = await androidPlugin.requestNotificationsPermission();
      return result ?? false;
    }
    return true;
  }
  
  // ✅ Check if notifications are enabled
  Future<bool> areNotificationsEnabled() async {
    if (!_initialized) await initialize();
    
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    
    if (androidPlugin != null) {
      return await androidPlugin.areNotificationsEnabled() ?? false;
    }
    return true;
  }
  

  // ============ TASK DEADLINE NOTIFICATIONS ============

  Future<void> scheduleDeadlineNotification({
    required String taskName,
    required DateTime deadline,
    required String taskId,
  }) async {
    if (!_initialized) await initialize();
    
    final now = DateTime.now();
    final hoursUntilDeadline = deadline.difference(now).inHours;
    
    if (hoursUntilDeadline < 0) return;
    
    if (hoursUntilDeadline <= 2 && hoursUntilDeadline > 0) {
      await _showImmediateNotification(
        title: '⚠️ Deadline Approaching',
        body: '$taskName is due in ${_formatTimeUntil(deadline)}',
        payload: 'deadline_$taskId',
      );
    }
    
    if (hoursUntilDeadline > 24) {
      await _scheduleAtSpecificTime(
        title: '📅 Deadline Tomorrow',
        body: '$taskName is due tomorrow',
        scheduledTime: deadline.subtract(const Duration(days: 1)),
        payload: 'deadline_$taskId',
      );
    }
    
    if (hoursUntilDeadline > 1) {
      await _scheduleAtSpecificTime(
        title: '⏰ Urgent Deadline',
        body: '$taskName is due in 1 hour',
        scheduledTime: deadline.subtract(const Duration(hours: 1)),
        payload: 'deadline_$taskId',
      );
    }
  }

  // ============ OVERDUE TASK ALERTS ============

  Future<void> scheduleOverdueSummary(List<String> overdueTasks) async {
    if (!_initialized) await initialize();
    if (overdueTasks.isEmpty) return;
    
    final body = overdueTasks.length == 1
        ? '${overdueTasks[0]} is overdue'
        : '${overdueTasks.length} tasks are overdue';
    
    await _showImmediateNotification(
      title: '❌ Overdue Tasks',
      body: body,
      payload: 'overdue_summary',
    );
  }

  // ============ CUSTOM USER REMINDERS ============

  Future<void> scheduleCustomReminder({
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String reminderId,
  }) async {
    if (!_initialized) await initialize();
    if (scheduledTime.isBefore(DateTime.now())) return;
    
    await _scheduleAtSpecificTime(
      title: title,
      body: body,
      scheduledTime: scheduledTime,
      payload: 'reminder_$reminderId',
    );
  }

  // ============ TASK POSTPONEMENT ALERTS ============

  Future<void> sendTaskPostponedAlert(String taskName, int timesPostponed) async {
    if (!_initialized) await initialize();
    if (timesPostponed < 2) return;
    
    String message;
    if (timesPostponed == 2) {
      message = 'You\'ve postponed "$taskName" twice. Time to tackle it?';
    } else if (timesPostponed <= 4) {
      message = '⚠️ "$taskName" postponed $timesPostponed times';
    } else {
      message = '🚨 "$taskName" postponed $timesPostponed times';
    }
    
    await _showImmediateNotification(
      title: '🤔 Productivity Insight',
      body: message,
      payload: 'postponed_${taskName.hashCode}',
    );
  }

  // ============ INACTIVITY REMINDERS ============

  Future<void> sendInactivityAlert({
    required String workspaceName,
    required int daysInactive,
  }) async {
    if (!_initialized) await initialize();
    if (daysInactive < 3) return;
    
    await _showImmediateNotification(
      title: '💡 Workspace Reminder',
      body: 'You haven\'t opened "$workspaceName" in $daysInactive days.',
      payload: 'inactivity_$workspaceName',
    );
  }

  // ============ DAILY PLANNING REMINDER ============

  Future<void> scheduleDailyPlanningReminder({required TimeOfDay time}) async {
    if (!_initialized) await initialize();
    
    final now = DateTime.now();
    DateTime scheduledDate = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    
    await _scheduleAtSpecificTime(
      title: '📝 Daily Planning',
      body: 'Plan tomorrow\'s tasks before ending the day.',
      scheduledTime: scheduledDate,
      payload: 'daily_planning',
    );
  }

  // ============ CANCEL NOTIFICATIONS ============

  Future<void> cancelNotification(String notificationId) async {
    await _plugin.cancel(notificationId.hashCode);
  }

  Future<void> cancelAllNotifications() async {
    await _plugin.cancelAll();
  }

  // ============ PRIVATE METHODS ============

  Future<void> _showImmediateNotification({
    required String title,
    required String body,
    required String payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'smart_hub_channel',
      'SmartHub Notifications',
      importance: Importance.high,
      priority: Priority.high,
      channelDescription: 'Task reminders and productivity alerts',
    );
    
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);
    
    await _plugin.show(
      payload.hashCode,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Future<void> _scheduleAtSpecificTime({
    required String title,
    required String body,
    required DateTime scheduledTime,
    required String payload,
  }) async {
    if (scheduledTime.isBefore(DateTime.now())) return;
    
    const androidDetails = AndroidNotificationDetails(
      'scheduled_reminders',
      'Scheduled Reminders',
      importance: Importance.high,
      priority: Priority.high,
    );
    
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);
    
    final tzScheduledTime = tz.TZDateTime.from(scheduledTime, tz.local);
    
    await _plugin.zonedSchedule(
      payload.hashCode,
      title,
      body,
      tzScheduledTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      payload: payload,
    );
  }

  String _formatTimeUntil(DateTime deadline) {
    final now = DateTime.now();
    final difference = deadline.difference(now);
    
    if (difference.inHours < 1) {
      return '${difference.inMinutes} minutes';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hours';
    } else {
      return '${difference.inDays} days';
    }
  }
}