import 'habit.dart';

/// Persisted record for one completion award.
class UserCompletion {
  const UserCompletion({
    required this.id,
    required this.habitName,
    required this.completedAt,
    required this.xpEarned,
  });
  final String id;
  final String habitName;
  final DateTime completedAt;
  final int xpEarned;

  /// Serializes the completion record, including its ISO 8601 timestamp.
  Map<String, dynamic> toJson() => {
    'id': id,
    'habitName': habitName,
    'completedAt': completedAt.toIso8601String(),
    'xpEarned': xpEarned,
  };

  /// Restores a completion record with defaults for missing optional values.
  factory UserCompletion.fromJson(Map<String, dynamic> json) => UserCompletion(
    id: json['id'] as String,
    habitName: json['habitName'] as String? ?? 'Quest',
    completedAt:
        DateTime.tryParse(json['completedAt'] as String? ?? '') ??
        DateTime.now(),
    xpEarned: (json['xpEarned'] as num?)?.toInt() ?? 0,
  );
}

/// Everything that belongs to one account: quests, score and preferences.
class UserProgress {
  UserProgress({
    required this.habits,
    required this.completedToday,
    this.totalXp = 0,
    this.totalCompletions = 0,
    this.longestStreak = 0,
    List<int>? weeklyXp,
    List<UserCompletion>? completionHistory,
    required this.lastActiveDate,
    this.isDarkMode = false,
    this.textScaleFactor = 1.0,
    this.notificationsEnabled = false,
  }) : weeklyXp = weeklyXp ?? List<int>.filled(7, 0),
       completionHistory = completionHistory ?? [];

  /// Fallback reward for legacy or invalid habits without an XP reward.
  static const xpPerCompletion = 25;
  final List<Habit> habits;
  final List<bool> completedToday;
  int totalXp;
  int totalCompletions;
  int longestStreak;

  /// XP earned on each day of the current week, Monday first.
  final List<int> weeklyXp;
  final List<UserCompletion> completionHistory;

  /// Last day (local date) the account was used; drives daily/weekly resets.
  DateTime lastActiveDate;
  bool isDarkMode;
  double textScaleFactor;
  bool notificationsEnabled;

  /// Derives the level from total XP rather than storing a separate level value.
  int get level {
    var currentLevel = 1;
    while (totalXp >= xpRequiredForLevel(currentLevel + 1)) {
      currentLevel++;
    }
    return currentLevel;
  }

  /// Returns the cumulative XP threshold; higher levels require more XP.
  static int xpRequiredForLevel(int level) {
    if (level < 1) throw ArgumentError.value(level, 'level');
    return 50 * level * (level - 1);
  }

  /// XP earned since reaching the current level.
  int get xpIntoLevel => totalXp - xpRequiredForLevel(level);

  /// Difference between the current and next cumulative XP thresholds.
  int get xpNeededForNextLevel =>
      xpRequiredForLevel(level + 1) - xpRequiredForLevel(level);

  /// Fraction of the current level completed, used by progress indicators.
  double get levelProgress => xpIntoLevel / xpNeededForNextLevel;

  /// Finds the highest current streak among all quests.
  int get currentStreak => habits.fold(
    0,
    (best, habit) => habit.streak > best ? habit.streak : best,
  );
  int get completedTodayCount =>
      completedToday.where((isComplete) => isComplete).length;

  /// Starting data for a brand-new account.
  factory UserProgress.newAccount(DateTime now) {
    const starterHabits = [
      Habit(
        id: 'drink-water',
        name: 'Drink Water',
        category: 'Wellness',
        description:
            'Keep a water bottle nearby and stay hydrated throughout the day.',
        xpReward: xpPerCompletion,
      ),
      Habit(
        id: 'study-one-hour',
        name: 'Study 1 Hour',
        category: 'Learning',
        description:
            'Spend one focused hour reviewing coursework or class notes.',
        xpReward: xpPerCompletion,
      ),
      Habit(
        id: 'morning-workout',
        name: 'Morning Workout',
        category: 'Fitness',
        description:
            'Make time for a short workout to start the morning with energy.',
        xpReward: xpPerCompletion,
      ),
      Habit(
        id: 'read-twenty-minutes',
        name: 'Read 20 Minutes',
        category: 'Reading',
        description:
            'Read a book or other useful material for at least 20 minutes.',
        xpReward: xpPerCompletion,
      ),
    ];
    return UserProgress(
      habits: List<Habit>.of(starterHabits),
      completedToday: List<bool>.filled(
        starterHabits.length,
        false,
        growable: true,
      ),
      lastActiveDate: _dateOnly(now),
    );
  }

  /// Marks quest [index] complete or incomplete today and updates its score.
  /// Updates streaks, XP and completion history while avoiding duplicate awards.
  void setCompletion(
    int index,
    bool isComplete,
    DateTime now, {
    int? xpEarned,
    String? completionId,
  }) {
    if (index < 0 || index >= habits.length || index >= completedToday.length) {
      return;
    }
    if (completedToday[index] == isComplete) return;
    // Convert Dart’s Monday-first weekday (1–7) to a zero-based list index.
    final weekday = now.weekday - 1;
    final habit = habits[index];
    final id = completionId ?? _completionId(habit, index, now);
    final reward = xpEarned ?? _rewardFor(habit);
    // Copy completion flags before updating the habit.
    final weekly = List<bool>.of(habit.weeklyCompletions);
    weekly[weekday] = isComplete;
    // An existing completion ID prevents awarding XP for the same record twice.
    if (isComplete && completionHistory.any((record) => record.id == id)) {
      completedToday[index] = true;
      habits[index] = habit.copyWith(weeklyCompletions: weekly);
      return;
    }
    completedToday[index] = isComplete;
    habits[index] = habit.copyWith(
      streak: (habit.streak + (isComplete ? 1 : -1)).clamp(0, 1 << 30),
      weeklyCompletions: weekly,
    );
    // Update aggregate statistics and retain the reward in completion history.
    if (isComplete) {
      totalCompletions++;
      totalXp += reward;
      weeklyXp[weekday] += reward;
      completionHistory.add(
        UserCompletion(
          id: id,
          habitName: habit.name,
          completedAt: now,
          xpEarned: reward,
        ),
      );
      if (habits[index].streak > longestStreak) {
        longestStreak = habits[index].streak;
      }
    } else {
      final recordIndex = completionHistory.indexWhere(
        (record) => record.id == id,
      );
      final removed = recordIndex < 0
          ? null
          : completionHistory.removeAt(recordIndex);
      // Reverse the original recorded reward even if the habit reward changed.
      final reversedReward = removed?.xpEarned ?? reward;
      totalCompletions = (totalCompletions - 1).clamp(0, 1 << 30);
      totalXp = (totalXp - reversedReward).clamp(0, 1 << 30);
      final recordWeekday = removed?.completedAt.weekday ?? now.weekday;
      weeklyXp[recordWeekday - 1] =
          (weeklyXp[recordWeekday - 1] - reversedReward).clamp(0, 1 << 30);
    }
  }

  /// Adds a quest and its completion flag at matching list indexes.
  void addHabit(Habit habit) {
    habits.add(habit);
    completedToday.add(false);
  }

  /// Removes a quest and its corresponding completion flag together.
  void removeHabitAt(int index) {
    if (index < 0 || index >= habits.length) return;
    habits.removeAt(index);
    if (index < completedToday.length) completedToday.removeAt(index);
  }

  /// Resets today's checkboxes on a new day and weekly stats on a new week.
  /// Total XP and completion history are retained across these resets.
  bool rollOver(DateTime now) {
    final today = _dateOnly(now);
    if (!today.isAfter(lastActiveDate)) return false;
    // Compare dates and week boundaries to determine which resets are needed.
    final daysAway = today.difference(lastActiveDate).inDays;
    final isNewWeek = !_startOfWeek(today)
        .isAtSameMomentAs(_startOfWeek(lastActiveDate));
    for (var i = 0; i < habits.length; i++) {
      // Break a streak after a missed day; otherwise retain the existing streak.
      final missed = daysAway > 1 || !completedToday[i];
      habits[i] = habits[i].copyWith(
        streak: missed ? 0 : habits[i].streak,
        weeklyCompletions: isNewWeek ? List<bool>.filled(7, false) : null,
      );
      completedToday[i] = false;
    }
    if (isNewWeek) weeklyXp.fillRange(0, 7, 0);
    lastActiveDate = today;
    return true;
  }

  /// Serializes all account progress for persistence through UserDataService.
  Map<String, dynamic> toJson() => {
    'habits': [for (final habit in habits) habit.toJson()],
    'completedToday': completedToday,
    'totalXp': totalXp,
    'totalCompletions': totalCompletions,
    'longestStreak': longestStreak,
    'weeklyXp': weeklyXp,
    'completionHistory': [
      for (final completion in completionHistory) completion.toJson(),
    ],
    'lastActiveDate': lastActiveDate.toIso8601String(),
    'isDarkMode': isDarkMode,
    'textScaleFactor': textScaleFactor,
    'notificationsEnabled': notificationsEnabled,
  };

  /// Restores account progress and supplies defaults for missing fields.
  factory UserProgress.fromJson(Map<String, dynamic> json) {
    final habits = [
      for (final habit in json['habits'] as List<dynamic>? ?? const [])
        Habit.fromJson(Map<String, dynamic>.from(habit as Map)),
    ];
    final completed = (json['completedToday'] as List<dynamic>? ?? const [])
        .map((value) => value == true)
        .toList();
    // Normalize completion flags so every restored habit has one matching flag.
    while (completed.length < habits.length) {
      completed.add(false);
    }
    if (completed.length > habits.length) {
      completed.removeRange(habits.length, completed.length);
    }
    final weeklyXp = (json['weeklyXp'] as List<dynamic>? ?? const [])
        .map((value) => (value as num).toInt())
        .toList();
    final history = [
      for (final record
          in json['completionHistory'] as List<dynamic>? ?? const [])
        UserCompletion.fromJson(Map<String, dynamic>.from(record as Map)),
    ];
    return UserProgress(
      habits: habits,
      completedToday: completed,
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      totalCompletions: (json['totalCompletions'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      weeklyXp: weeklyXp.length == 7 ? weeklyXp : null,
      completionHistory: history,
      lastActiveDate: _dateOnly(
        DateTime.tryParse(json['lastActiveDate'] as String? ?? '') ??
            DateTime.now(),
      ),
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      textScaleFactor: (json['textScaleFactor'] as num?)?.toDouble() ?? 1.0,
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? false,
    );
  }
  static int _rewardFor(Habit habit) =>
      habit.xpReward > 0 ? habit.xpReward : xpPerCompletion;

  /// Identifies a completion by habit and calendar date.
  static String _completionId(Habit habit, int index, DateTime now) {
    final habitId = habit.id ?? 'habit-$index';
    return '$habitId-${now.year}-${now.month}-${now.day}';
  }

  /// Removes time-of-day information for calendar-date comparisons.
  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Finds the Monday of the given calendar week.
  static DateTime _startOfWeek(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));
}
