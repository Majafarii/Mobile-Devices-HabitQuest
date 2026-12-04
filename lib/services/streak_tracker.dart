import 'progress_tracker.dart';

class StreakTracker {
  const StreakTracker(this.records);

  final List<CompletionRecord> records;

  static final RegExp _dateSuffix = RegExp(r'-\d{4}-\d{1,2}-\d{1,2}$');

  // Finds the longest streak for any single habit.
  int get longestStreak {
    final daysByHabit = _daysByHabit();
    var longest = 0;

    for (final completedDays in daysByHabit.values) {
      final sortedDays = completedDays.toList()..sort();

      var streak = 0;
      DateTime? previousDay;

      for (final day in sortedDays) {
        if (previousDay != null && _nextDay(previousDay) == day) {
          streak++;
        } else {
          streak = 1;
        }

        if (streak > longest) {
          longest = streak;
        }

        previousDay = day;
      }
    }

    return longest;
  }

  // Finds the best active streak across all habits.
  int currentStreak(DateTime today) {
    final todayDate = _dateOnly(today);
    final yesterday = _previousDay(todayDate);
    var longest = 0;

    for (final completedDays in _daysByHabit().values) {
      DateTime? day;

      if (completedDays.contains(todayDate)) {
        day = todayDate;
      } else if (completedDays.contains(yesterday)) {
        day = yesterday;
      }

      var streak = 0;

      while (day != null && completedDays.contains(day)) {
        streak++;
        day = _previousDay(day);
      }

      if (streak > longest) {
        longest = streak;
      }
    }

    return longest;
  }

  // Checks whether every selected habit was completed
  // during a full Monday-to-Sunday week.
  bool hasPerfectWeek({
    required List<String> habitIds,
    required DateTime today,
  }) {
    if (habitIds.isEmpty) return false;

    final daysByHabit = _daysByHabit();
    final todayDate = _dateOnly(today);
    final weekStarts = <DateTime>{};

    for (final record in records) {
      final day = _dateOnly(record.completedAt);

      if (!day.isAfter(todayDate)) {
        weekStarts.add(_weekStart(day));
      }
    }

    for (final monday in weekStarts) {
      final sunday = DateTime(monday.year, monday.month, monday.day + 6);

      // Only count weeks that have fully finished.
      if (sunday.isAfter(todayDate)) continue;

      final allHabitsCompleted = habitIds.every((habitId) {
        final completedDays = daysByHabit[habitId];

        if (completedDays == null) return false;

        for (var offset = 0; offset < 7; offset++) {
          final day = DateTime(monday.year, monday.month, monday.day + offset);

          if (!completedDays.contains(day)) {
            return false;
          }
        }

        return true;
      });

      if (allHabitsCompleted) {
        return true;
      }
    }

    return false;
  }

  // Groups saved completions by habit and date.
  Map<String, Set<DateTime>> _daysByHabit() {
    final result = <String, Set<DateTime>>{};

    for (final record in records) {
      // Remove the date suffix to find the original habit ID.
      final habitId = record.id.replaceFirst(_dateSuffix, '');
      final day = _dateOnly(record.completedAt);

      result.putIfAbsent(habitId, () => <DateTime>{}).add(day);
    }

    return result;
  }

  static DateTime _dateOnly(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  static DateTime _nextDay(DateTime day) =>
      DateTime(day.year, day.month, day.day + 1);

  static DateTime _previousDay(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);

  static DateTime _weekStart(DateTime day) =>
      DateTime(day.year, day.month, day.day - day.weekday + 1);
}
