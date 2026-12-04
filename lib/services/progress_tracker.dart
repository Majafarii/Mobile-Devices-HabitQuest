// Stores information about a completed quest.
class CompletionRecord {
  const CompletionRecord({
    required this.id,
    required this.habitName,
    required this.completedAt,
    required this.xpEarned,
  });

  final String id;
  final String habitName;
  final DateTime completedAt;
  final int xpEarned;
}

// Stores the XP and quest count for one day.
class DailyProgress {
  const DailyProgress({
    required this.date,
    required this.xp,
    required this.completions,
  });

  final DateTime date;
  final int xp;
  final int completions;
}

class ProgressTracker {
  const ProgressTracker(this.records);

  final List<CompletionRecord> records;

  // Calculates the total XP from saved completions.
  int get totalXp => records.fold(0, (sum, record) => sum + record.xpEarned);

  int get totalCompletions => records.length;

  // Returns the five most recent completed quests.
  List<CompletionRecord> get recentCompletions {
    final sorted = List<CompletionRecord>.from(records);

    sorted.sort((a, b) => b.completedAt.compareTo(a.completedAt));

    return sorted.take(5).toList();
  }

  // Prepares the last seven days of data for the charts.
  List<DailyProgress> lastSevenDays(DateTime today) {
    final currentDate = DateTime(today.year, today.month, today.day);

    return List.generate(7, (index) {
      final day = DateTime(
        currentDate.year,
        currentDate.month,
        currentDate.day - 6 + index,
      );

      var dailyXp = 0;
      var dailyCompletions = 0;

      // Adds XP and completions that happened on this day.
      for (final record in records) {
        if (_sameDay(record.completedAt, day)) {
          dailyXp += record.xpEarned;
          dailyCompletions++;
        }
      }

      return DailyProgress(
        date: day,
        xp: dailyXp,
        completions: dailyCompletions,
      );
    });
  }

  // Checks whether two dates are on the same day.
  bool _sameDay(DateTime first, DateTime second) {
    return first.year == second.year &&
        first.month == second.month &&
        first.day == second.day;
  }
}
