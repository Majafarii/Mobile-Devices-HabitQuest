import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habitquest/models/habit.dart';
import 'package:habitquest/services/notification_service.dart';

void main() {
  group('parseReminderTime', () {
    test('reads 12 hour times', () {
      expect(
        NotificationService.parseReminderTime('8:30 AM'),
        const TimeOfDay(hour: 8, minute: 30),
      );
      expect(
        NotificationService.parseReminderTime('8:05 pm'),
        const TimeOfDay(hour: 20, minute: 5),
      );
    });

    test('handles midnight and noon', () {
      expect(
        NotificationService.parseReminderTime('12:00 AM'),
        const TimeOfDay(hour: 0, minute: 0),
      );
      expect(
        NotificationService.parseReminderTime('12:15 PM'),
        const TimeOfDay(hour: 12, minute: 15),
      );
    });

    test('reads 24 hour times', () {
      expect(
        NotificationService.parseReminderTime('20:45'),
        const TimeOfDay(hour: 20, minute: 45),
      );
    });

    test('returns null for empty or bad text', () {
      expect(NotificationService.parseReminderTime(null), isNull);
      expect(NotificationService.parseReminderTime(''), isNull);
      expect(NotificationService.parseReminderTime('soon'), isNull);
      expect(NotificationService.parseReminderTime('25:00'), isNull);
      expect(NotificationService.parseReminderTime('13:00 PM'), isNull);
      expect(NotificationService.parseReminderTime('9:75'), isNull);
    });
  });

  group('reminderIdFor', () {
    test('is stable and positive', () {
      const habit = Habit(id: 'zain-123-0', name: 'Read');
      final first = NotificationService.reminderIdFor(habit);
      expect(NotificationService.reminderIdFor(habit), first);
      expect(first, isNonNegative);
    });

    test('differs between habits', () {
      const a = Habit(id: 'a-1', name: 'Read');
      const b = Habit(id: 'b-2', name: 'Read');
      expect(
        NotificationService.reminderIdFor(a),
        isNot(NotificationService.reminderIdFor(b)),
      );
    });
  });
}
