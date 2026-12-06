import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/habit.dart';

/// Handles all the local reminder notifications (no push server needed).
///
/// Call [init] once in main() before using anything else.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;

  static const _channelId = 'habit_reminders';
  static const _channelName = 'Quest reminders';

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminders for quests and streaks',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> init() async {
    if (_ready) return;

    // timezone setup, otherwise scheduled times come out in UTC
    tz_data.initializeTimeZones();
    final localZone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localZone.identifier));

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  /// Android 13+ needs the user to say yes first. Returns true if allowed.
  Future<bool> requestPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } catch (error) {
      // Not on Android (or the plugin isn't ready), so treat it as "no".
      debugPrint('Could not ask for notification permission: $error');
      return false;
    }
  }

  /// Schedules a reminder that repeats every day at [time].
  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
  }) async {
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: _nextInstanceOf(time),
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Same idea but only fires once a week, on [weekday] (DateTime.monday...).
  Future<void> scheduleWeeklyReminder({
    required int id,
    required String title,
    required String body,
    required TimeOfDay time,
    required int weekday,
  }) async {
    var date = _nextInstanceOf(time);
    while (date.weekday != weekday) {
      date = date.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: date,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  /// Fires right away, handy for "streak on the line" type warnings.
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
  }) async {
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  /// Rebuilds every reminder from the habits' saved reminder times.
  ///
  /// We clear everything first so edited or deleted habits never leave an
  /// old reminder behind, then schedule one for each habit that has a time.
  /// Pass [enabled] = false to just clear them (notifications switched off).
  Future<void> syncHabitReminders(
    List<Habit> habits, {
    required bool enabled,
  }) async {
    if (!_ready) return;

    await _plugin.cancelAll();
    if (!enabled) return;

    for (final habit in habits) {
      final time = parseReminderTime(habit.reminderTime);
      if (time == null) continue;

      final id = reminderIdFor(habit);
      final title = 'Quest reminder';
      final body = "Time for '${habit.name}'. Keep your streak going!";

      if (habit.frequency == 'Weekly') {
        // Weekly habits have no day picker yet, so we remind on Mondays.
        await scheduleWeeklyReminder(
          id: id,
          title: title,
          body: body,
          time: time,
          weekday: DateTime.monday,
        );
      } else {
        await scheduleDailyReminder(
          id: id,
          title: title,
          body: body,
          time: time,
        );
      }
    }
  }

  /// Turns the saved reminder text back into a [TimeOfDay].
  ///
  /// The time picker saves text like "8:30 AM" or "20:30" depending on the
  /// phone's 12/24 hour setting, so we have to handle both. Returns null if
  /// the text is empty or can't be read.
  static TimeOfDay? parseReminderTime(String? text) {
    if (text == null) return null;

    final match = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AaPp][Mm])?\s*$')
        .firstMatch(text);
    if (match == null) return null;

    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)?.toLowerCase();

    if (minute > 59) return null;

    if (period != null) {
      // 12 hour clock: 12 AM is midnight and 12 PM is noon.
      if (hour < 1 || hour > 12) return null;
      if (period == 'am' && hour == 12) hour = 0;
      if (period == 'pm' && hour != 12) hour += 12;
    } else if (hour > 23) {
      return null;
    }

    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Notification ids have to be ints, so build a stable positive one
  /// from the habit's id (the same habit always gets the same id).
  static int reminderIdFor(Habit habit) {
    final key = habit.id ?? habit.name;
    var hash = 0;
    for (final unit in key.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }

  Future<void> cancelReminder(int id) => _plugin.cancel(id: id);

  Future<void> cancelAll() => _plugin.cancelAll();

  // next time the clock hits [time], today if it hasn't passed yet
  tz.TZDateTime _nextInstanceOf(TimeOfDay time) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}
