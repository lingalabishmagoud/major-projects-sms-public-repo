import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'reminder_alarm_page.dart';

class LocalDataService {
  static const String _todoKey = 'local_todos';
  static const String _reminderKey = 'local_reminders';
  static final _notifications = FlutterLocalNotificationsPlugin();
  static GlobalKey<NavigatorState>? _navigatorKey;

  static Future<void> init({GlobalKey<NavigatorState>? navigatorKey}) async {
    _navigatorKey = navigatorKey;
    if (kIsWeb) return; // Notifications and permissions not fully supported/needed on web
    
    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
      const initSettings = InitializationSettings(android: androidSettings);
      
      await _notifications.initialize(
          initSettings,
          onDidReceiveNotificationResponse: (response) {
              if (response.payload != null && _navigatorKey?.currentState != null) {
                try {
                  final payload = jsonDecode(response.payload!);
                  _navigatorKey!.currentState!.push(
                    MaterialPageRoute(builder: (_) => ReminderAlarmPage(payload: payload))
                  );
                } catch (e) {
                  debugPrint('Error parsing notification payload: $e');
                }
              }
          }
      );
      
      tz_data.initializeTimeZones();
      
      // Check if app was launched by notification
      final NotificationAppLaunchDetails? launchDetails = await _notifications.getNotificationAppLaunchDetails();
      if (launchDetails != null && launchDetails.didNotificationLaunchApp && launchDetails.notificationResponse?.payload != null) {
         Future.delayed(const Duration(milliseconds: 500), () {
          if (_navigatorKey?.currentState != null) {
               try {
                  final payload = jsonDecode(launchDetails.notificationResponse!.payload!);
                  _navigatorKey!.currentState!.push(
                    MaterialPageRoute(builder: (_) => ReminderAlarmPage(payload: payload))
                  );
                } catch (e) {
                  debugPrint('Error parsing launch payload: $e');
                }
          }
         });
      }

      await Permission.notification.request();
      if (await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    } catch (e) {
      debugPrint('LocalDataService init bypassed due to error: $e');
    }
  }

  // ================= TODOs =================

  static Future<List<Map<String, dynamic>>> getTodos() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_todoKey);
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(data));
  }

  static Future<void> saveTodos(List<Map<String, dynamic>> todos) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_todoKey, jsonEncode(todos));
  }

  static Future<void> addTodo(Map<String, dynamic> todo) async {
    final todos = await getTodos();
    todos.add(todo);
    await saveTodos(todos);
    _scheduleTodoNotification(todo);
  }

  static Future<void> updateTodo(Map<String, dynamic> updatedTodo) async {
    final todos = await getTodos();
    final index = todos.indexWhere((e) => e['id'] == updatedTodo['id']);
    if (index != -1) {
      todos[index] = updatedTodo;
      await saveTodos(todos);
      _scheduleTodoNotification(updatedTodo);
    }
  }

  static Future<void> deleteTodo(String id) async {
    final todos = await getTodos();
    todos.removeWhere((e) => e['id'] == id);
    await saveTodos(todos);
    _notifications.cancel(id.hashCode);
  }

  static Future<void> toggleTodo(String id) async {
    final todos = await getTodos();
    final index = todos.indexWhere((e) => e['id'] == id);
    if (index != -1) {
      todos[index]['isDone'] = !todos[index]['isDone'];
      await saveTodos(todos);
      
      if (todos[index]['isDone']) {
         _notifications.cancel(id.hashCode);
      } else {
         _scheduleTodoNotification(todos[index]);
      }
    }
  }

  static Future<void> _scheduleTodoNotification(Map<String, dynamic> todo) async {
    if (todo['isDone'] == true) return;
    if (todo['dueDate'] != null) {
      final dueDate = DateTime.parse(todo['dueDate']);
      if (dueDate.isAfter(DateTime.now())) {
        await _scheduleNotification(
          id: todo['id'].hashCode,
          title: 'Todo Reminder',
          body: todo['title'],
          date: dueDate
        );
      }
    }
  }

  // ================= REMINDERS =================

  static Future<List<Map<String, dynamic>>> getReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString(_reminderKey);
    if (data == null) return [];
    return List<Map<String, dynamic>>.from(jsonDecode(data));
  }

  static Future<void> saveReminders(List<Map<String, dynamic>> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_reminderKey, jsonEncode(reminders));
  }

  static Future<void> addReminder(Map<String, dynamic> reminder) async {
    final reminders = await getReminders();
    reminders.add(reminder);
    await saveReminders(reminders);
    _scheduleReminderNotification(reminder);
  }

  static Future<void> updateReminder(Map<String, dynamic> updatedReminder) async {
    final reminders = await getReminders();
    final index = reminders.indexWhere((e) => e['id'] == updatedReminder['id']);
    if (index != -1) {
      reminders[index] = updatedReminder;
      await saveReminders(reminders);
      
      // Re-schedule
      _notifications.cancel(updatedReminder['id'].hashCode);
      _scheduleReminderNotification(updatedReminder);
    }
  }

  static Future<void> deleteReminder(String id) async {
    final reminders = await getReminders();
    reminders.removeWhere((e) => e['id'] == id);
    await saveReminders(reminders);
    _notifications.cancel(id.hashCode);
  }

  static Future<void> deleteReminders(List<String> ids) async {
    final reminders = await getReminders();
    reminders.removeWhere((e) => ids.contains(e['id']));
    await saveReminders(reminders);
    for (var id in ids) {
      _notifications.cancel(id.hashCode);
    }
  }

  static Future<void> toggleReminder(String id, bool isActive) async {
    final reminders = await getReminders();
    final index = reminders.indexWhere((e) => e['id'] == id);
    if (index != -1) {
      reminders[index]['active'] = isActive;
      await saveReminders(reminders);
      
      if (!isActive) {
        _notifications.cancel(id.hashCode);
      } else {
        _scheduleReminderNotification(reminders[index]);
      }
    }
  }

  static Future<void> cleanupPastReminders() async {
    final reminders = await getReminders();
    final now = DateTime.now();
    bool changed = false;

    reminders.removeWhere((r) {
      // If it has repeatDays, it's a recurring alarm, don't delete
      final repeatDays = (r['repeatDays'] as List<dynamic>?)?.cast<int>() ?? [];
      if (repeatDays.isNotEmpty) return false;

      // If one-time, check if past
      if (r['dateTime'] != null) {
        final dt = DateTime.parse(r['dateTime']);
        if (dt.isBefore(now)) {
           changed = true;
           // Also cancel notification just in case
           _notifications.cancel(r['id'].hashCode);
           _notifications.cancel(r['id'].hashCode + 1);
           return true; 
        }
      }
      return false;
    });

    if (changed) {
      await saveReminders(reminders);
    }
  }

  static Future<void> _scheduleReminderNotification(Map<String, dynamic> reminder) async {
    if (reminder['active'] == false) return;
    
    // Safety cancel previous for this ID to prevent duplicates if any
    await _notifications.cancel(reminder['id'].hashCode);
    await _notifications.cancel(reminder['id'].hashCode + 1); // Cancel pre-notification if any

    if (reminder['dateTime'] == null) return;
    
    final dt = DateTime.parse(reminder['dateTime']);
    final isAlarm = reminder['type'] == 'alarm';
    final repeatDays = (reminder['repeatDays'] as List<dynamic>?)?.cast<int>() ?? [];

    if (isAlarm && repeatDays.isNotEmpty) {
      // Schedule Repeating Alarm for each day
      for (var day in repeatDays) {
           await _scheduleRepeatingNotification(
             id: reminder['id'].hashCode + day, // Unique ID per day per alarm
             title: reminder['title'],
             body: 'Alarm',
             time: TimeOfDay.fromDateTime(dt),
             day: day,
             payload: reminder,
           );
      }
    } else {
      // One-time Reminder / Alarm
      if (dt.isAfter(DateTime.now())) {
         // 1. Schedule Pre-Notification (3 mins before)
         final preTime = dt.subtract(const Duration(minutes: 3));
         if (preTime.isAfter(DateTime.now())) {
            await _schedulePreNotification(
              id: reminder['id'].hashCode + 1,
              title: 'Upcoming: ${reminder['title']}',
              date: preTime,
            );
         }

         // 2. Schedule Main Alarm/Reminder
         await _scheduleNotification(
          id: reminder['id'].hashCode,
          title: reminder['title'],
          body: reminder['description'] ?? 'Alarm',
          date: dt,
          isAlarm: isAlarm,
          payload: reminder,
        );
      }
    }
  }

  static Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime date,
    bool isAlarm = false,
    Map<String, dynamic>? payload,
  }) async {
    try {
      // Use a versioned channel ID to ensure settings reset on device
      const String channelId = 'student_alarm_channel_v5'; 
      
      await _notifications.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(date, tz.local),
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            isAlarm ? 'High Priority Alarms' : 'Reminders',
            channelDescription: 'Full screen alarms and reminders',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true, 
            category: AndroidNotificationCategory.alarm,
            visibility: NotificationVisibility.public,
            audioAttributesUsage: AudioAttributesUsage.alarm,
            playSound: true,
            // Force heads-up on unlocked screens too
            ticker: title,
            ongoing: isAlarm,
            autoCancel: !isAlarm,
            // Add action to ensure it looks distinct
            actions: <AndroidNotificationAction>[
               if (isAlarm) const AndroidNotificationAction('stop_action', 'STOP', showsUserInterface: true, cancelNotification: true),
               const AndroidNotificationAction('view_action', 'VIEW', showsUserInterface: true),
            ],
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        payload: jsonEncode(payload ?? {'title': title, 'body': body}),
      );
    } catch (e) {
      debugPrint('Error scheduling notification: $e');
    }
  }

  static Future<void> _scheduleRepeatingNotification({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    required int day,
    required Map<String, dynamic> payload,
  }) async {
      // Find next occurrence of this day and time
      final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
      
      while (scheduledDate.weekday != day || scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      await _notifications.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'student_alarm_channel',
            'Alarms',
            channelDescription: 'Repeating Alarms',
            importance: Importance.max,
            priority: Priority.max,
            fullScreenIntent: true,
            category: AndroidNotificationCategory.alarm,
            playSound: true,
            ongoing: true,
            autoCancel: false,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime, // Magic for weekly repeat
        payload: jsonEncode(payload),
      );
  }

  static Future<void> _schedulePreNotification({
    required int id,
    required String title,
    required DateTime date,
  }) async {
    await _notifications.zonedSchedule(
      id,
      title,
      'Starts in 3 minutes. Tap to dismiss early.',
      tz.TZDateTime.from(date, tz.local),
       const NotificationDetails(
        android: AndroidNotificationDetails(
          'student_pre_alarm',
          'Upcoming Alarms',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          category: AndroidNotificationCategory.status,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}
