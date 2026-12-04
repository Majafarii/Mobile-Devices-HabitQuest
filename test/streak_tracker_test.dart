import 'package:flutter_test/flutter_test.dart';
import 'package:habitquest/services/progress_tracker.dart';
import 'package:habitquest/services/streak_tracker.dart';

CompletionRecord makeCompletion(String habitId, DateTime date) {
  return CompletionRecord(
    id: '$habitId-${date.year}-${date.month}-${date.day}',
    habitName: habitId,
    completedAt: date,
    xpEarned: 25,
  );
}

void main() {
  group('Streak Tracker Tests', () {
    test('starts with no streaks', () {
      const tracker = StreakTracker([]);

      expect(tracker.longestStreak, 0);
      expect(tracker.currentStreak(DateTime(2026, 12, 4)), 0);
    });

    test('different habits on one day do not create a long streak', () {
      final tracker = StreakTracker([
        makeCompletion('water', DateTime(2026, 12, 4)),
        makeCompletion('study', DateTime(2026, 12, 4)),
        makeCompletion('reading', DateTime(2026, 12, 4)),
      ]);

      expect(tracker.longestStreak, 1);
    });

    test('seven consecutive days create a seven-day streak', () {
      final records = [
        for (var day = 1; day <= 7; day++)
          makeCompletion('water', DateTime(2026, 12, day)),
      ];

      final tracker = StreakTracker(records);

      expect(tracker.longestStreak, 7);
    });

    test('duplicate completions do not increase a streak', () {
      final record = makeCompletion('water', DateTime(2026, 12, 4));

      final tracker = StreakTracker([record, record]);

      expect(tracker.longestStreak, 1);
    });

    test('a missed day breaks the streak', () {
      final tracker = StreakTracker([
        makeCompletion('water', DateTime(2026, 12, 1)),
        makeCompletion('water', DateTime(2026, 12, 2)),
        makeCompletion('water', DateTime(2026, 12, 4)),
        makeCompletion('water', DateTime(2026, 12, 5)),
        makeCompletion('water', DateTime(2026, 12, 6)),
      ]);

      expect(tracker.longestStreak, 3);
    });

    test('current streak can continue from yesterday', () {
      final tracker = StreakTracker([
        makeCompletion('water', DateTime(2026, 12, 2)),
        makeCompletion('water', DateTime(2026, 12, 3)),
      ]);

      expect(tracker.currentStreak(DateTime(2026, 12, 4)), 2);
      expect(tracker.currentStreak(DateTime(2026, 12, 5)), 0);
    });

    test('streaks work across month boundaries', () {
      final tracker = StreakTracker([
        makeCompletion('water', DateTime(2026, 11, 30)),
        makeCompletion('water', DateTime(2026, 12, 1)),
        makeCompletion('water', DateTime(2026, 12, 2)),
      ]);

      expect(tracker.longestStreak, 3);
    });

    test('perfect week requires all seven days for every habit', () {
      final records = <CompletionRecord>[];

      // November 23, 2026 was a Monday.
      for (var day = 23; day <= 29; day++) {
        records.add(makeCompletion('water', DateTime(2026, 11, day)));
        records.add(makeCompletion('study', DateTime(2026, 11, day)));
      }

      final tracker = StreakTracker(records);

      expect(
        tracker.hasPerfectWeek(
          habitIds: ['water', 'study'],
          today: DateTime(2026, 12, 4),
        ),
        true,
      );

      // The same week cannot count before Sunday.
      expect(
        tracker.hasPerfectWeek(
          habitIds: ['water', 'study'],
          today: DateTime(2026, 11, 28),
        ),
        false,
      );
    });

    test('perfect week stays locked when one day is missing', () {
      final records = <CompletionRecord>[];

      for (var day = 23; day <= 29; day++) {
        records.add(makeCompletion('water', DateTime(2026, 11, day)));

        if (day != 25) {
          records.add(makeCompletion('study', DateTime(2026, 11, day)));
        }
      }

      final tracker = StreakTracker(records);

      expect(
        tracker.hasPerfectWeek(
          habitIds: ['water', 'study'],
          today: DateTime(2026, 12, 4),
        ),
        false,
      );
    });

    test('perfect week cannot unlock without habits', () {
      const tracker = StreakTracker([]);

      expect(
        tracker.hasPerfectWeek(habitIds: [], today: DateTime(2026, 12, 4)),
        false,
      );
    });
  });
}
