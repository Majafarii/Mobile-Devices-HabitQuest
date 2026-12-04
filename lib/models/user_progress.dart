import 'habit.dart';

/// Stores information about a completed habit and its XP reward.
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

  /// Converts the completion object into a map for local storage.
  Map<String, dynamic> toJson() => {
    'id': id,
    'habitName': habitName,
    'completedAt': completedAt.toIso8601String(),
    'xpEarned': xpEarned,
  };

  /// Creates a completion object from previously saved data.
  factory UserCompletion.fromJson(Map<String, dynamic> json) => UserCompletion(
    id: json['id'] as String,
    habitName: json['habitName'] as String? ?? 'Quest',
    completedAt:
        DateTime.tryParse(json['completedAt'] as String? ?? '') ??
        DateTime.now(),
    xpEarned: (json['xpEarned'] as num?)?.toInt() ?? 0,
  );
}

/// Stores the habits, XP, streaks and settings for one user account.
class UserProgress {
  UserProgress({
    required this.habits,
    required this.completedToday,
    this.totalXp = 0,
    this.totalCompletions = 0,
    this.longestStreak = 0,
    List<int>? weeklyXp,
    List<UserCompletion>? completionHistory,
    Set<String>? unlockedAchievementIds,
    required this.lastActiveDate,
    this.isDarkMode = false,
    this.textScaleFactor = 1.0,
    this.notificationsEnabled = false,
  }) : weeklyXp = weeklyXp ?? List<int>.filled(7, 0),
       completionHistory = completionHistory ?? [],
       unlockedAchievementIds = unlockedAchievementIds ?? <String>{};

  // Default XP reward if a habit does not have a valid reward.
  static const xpPerCompletion = 25;

  final List<Habit> habits;

  // Each boolean matches a habit at the same index in the habits list.
  final List<bool> completedToday;

  int totalXp;
  int totalCompletions;
  int longestStreak;

  // Stores the XP earned each day, starting with Monday at index 0.
  final List<int> weeklyXp;

  final List<UserCompletion> completionHistory;

  // Saves earned achievement badges for this account.
  final Set<String> unlockedAchievementIds;

  // Used to check when daily and weekly progress needs to reset.
  DateTime lastActiveDate;

  bool isDarkMode;
  double textScaleFactor;
  bool notificationsEnabled;

  /// Calculates the user's level based on their total XP.
  int get level {
    var currentLevel = 1;

    // Keep increasing the level while the user has enough XP.
    while (totalXp >= xpRequiredForLevel(currentLevel + 1)) {
      currentLevel++;
    }

    return currentLevel;
  }

  /// Returns the total XP required to reach a specific level.
  static int xpRequiredForLevel(int level) {
    if (level < 1) throw ArgumentError.value(level, 'level');

    // Higher levels require more XP to reach.
    return 50 * level * (level - 1);
  }

  /// Calculates how much XP was earned within the current level.
  int get xpIntoLevel => totalXp - xpRequiredForLevel(level);

  /// Calculates the XP required to go from this level to the next.
  int get xpNeededForNextLevel =>
      xpRequiredForLevel(level + 1) - xpRequiredForLevel(level);

  /// Returns a decimal value used to display the XP progress bar.
  double get levelProgress => xpIntoLevel / xpNeededForNextLevel;

  /// Finds the highest current streak from the list of habits.
  int get currentStreak => habits.fold(
    0,
    (best, habit) => habit.streak > best ? habit.streak : best,
  );

  /// Counts how many habits have been completed today.
  int get completedTodayCount =>
      completedToday.where((isComplete) => isComplete).length;

  /// Creates default progress and starter habits for a new account.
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

    // Create separate lists so each account has its own progress.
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

  /// Updates XP, streaks and completion history when a habit
  /// is marked complete or incomplete.
  void setCompletion(
    int index,
    bool isComplete,
    DateTime now, {
    int? xpEarned,
    String? completionId,
  }) {
    // Make sure the index exists in both lists before accessing it.
    if (index < 0 || index >= habits.length || index >= completedToday.length) {
      return;
    }

    // Nothing needs to change if the completion status is already the same.
    if (completedToday[index] == isComplete) return;

    // DateTime weekdays start at 1, but list indexes start at 0.
    final weekday = now.weekday - 1;
    final habit = habits[index];
    final id = completionId ?? _completionId(habit, index, now);
    final reward = xpEarned ?? _rewardFor(habit);

    // Copy the weekly list before changing the completion status.
    final weekly = List<bool>.of(habit.weeklyCompletions);
    weekly[weekday] = isComplete;

    // Check the completion ID so the same completion
    // does not reward the user with XP twice.
    if (isComplete && completionHistory.any((record) => record.id == id)) {
      completedToday[index] = true;
      habits[index] = habit.copyWith(weeklyCompletions: weekly);
      return;
    }

    completedToday[index] = isComplete;

    // Increase or decrease the streak depending on the completion status.
    // Clamp keeps the streak from becoming negative.
    habits[index] = habit.copyWith(
      streak: (habit.streak + (isComplete ? 1 : -1)).clamp(0, 1 << 30),
      weeklyCompletions: weekly,
    );

    if (isComplete) {
      // Update the user's XP and completion count.
      totalCompletions++;
      totalXp += reward;
      weeklyXp[weekday] += reward;

      // Save the completion details so they can be restored later.
      completionHistory.add(
        UserCompletion(
          id: id,
          habitName: habit.name,
          completedAt: now,
          xpEarned: reward,
        ),
      );

      // Update the longest streak if the user reaches a new record.
      if (habits[index].streak > longestStreak) {
        longestStreak = habits[index].streak;
      }
    } else {
      // Find and remove the previous completion record.
      final recordIndex = completionHistory.indexWhere(
        (record) => record.id == id,
      );

      final removed = recordIndex < 0
          ? null
          : completionHistory.removeAt(recordIndex);

      // Remove the original XP reward when a habit is unchecked.
      final reversedReward = removed?.xpEarned ?? reward;

      totalCompletions = (totalCompletions - 1).clamp(0, 1 << 30);
      totalXp = (totalXp - reversedReward).clamp(0, 1 << 30);

      final recordWeekday = removed?.completedAt.weekday ?? now.weekday;

      weeklyXp[recordWeekday - 1] =
          (weeklyXp[recordWeekday - 1] - reversedReward).clamp(0, 1 << 30);
    }
  }

  /// Adds a new habit with an incomplete status by default.
  void addHabit(Habit habit) {
    habits.add(habit);
    completedToday.add(false);
  }

  /// Removes the habit and its completion status from both lists.
  void removeHabitAt(int index) {
    if (index < 0 || index >= habits.length) return;

    habits.removeAt(index);

    // Keep the indexes in both lists matching after deletion.
    if (index < completedToday.length) completedToday.removeAt(index);
  }

  /// Resets daily and weekly progress when the date changes.
  /// Total XP and completion history are kept.
  bool rollOver(DateTime now) {
    final today = _dateOnly(now);

    // No reset is needed if a new day has not started.
    if (!today.isAfter(lastActiveDate)) return false;

    // Check how many days have passed and whether a new week started.
    final daysAway = today.difference(lastActiveDate).inDays;
    final isNewWeek = !_startOfWeek(today)
        .isAtSameMomentAs(_startOfWeek(lastActiveDate));

    for (var i = 0; i < habits.length; i++) {
      // Reset the streak if the user missed a day.
      final missed = daysAway > 1 || !completedToday[i];

      habits[i] = habits[i].copyWith(
        streak: missed ? 0 : habits[i].streak,
        weeklyCompletions: isNewWeek ? List<bool>.filled(7, false) : null,
      );

      // Mark each habit incomplete at the start of a new day.
      completedToday[i] = false;
    }

    // Start a new weekly XP list when a new week begins.
    if (isNewWeek) weeklyXp.fillRange(0, 7, 0);

    lastActiveDate = today;
    return true;
  }

  /// Converts all user progress into a map so UserDataService
  /// can save it as JSON using SharedPreferences.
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
    'unlockedAchievementIds': unlockedAchievementIds.toList(),
    'lastActiveDate': lastActiveDate.toIso8601String(),
    'isDarkMode': isDarkMode,
    'textScaleFactor': textScaleFactor,
    'notificationsEnabled': notificationsEnabled,
  };

  /// Creates a UserProgress object from saved local storage data.
  factory UserProgress.fromJson(Map<String, dynamic> json) {
    // Convert each saved habit map back into a Habit object.
    final habits = [
      for (final habit in json['habits'] as List<dynamic>? ?? const [])
        Habit.fromJson(Map<String, dynamic>.from(habit as Map)),
    ];

    final completed = (json['completedToday'] as List<dynamic>? ?? const [])
        .map((value) => value == true)
        .toList();

    // Make sure every habit has a matching completion status.
    while (completed.length < habits.length) {
      completed.add(false);
    }

    // Remove extra completion values if there are fewer habits.
    if (completed.length > habits.length) {
      completed.removeRange(habits.length, completed.length);
    }

    final weeklyXp = (json['weeklyXp'] as List<dynamic>? ?? const [])
        .map((value) => (value as num).toInt())
        .toList();

    // Restore the list of previous habit completions.
    final history = [
      for (final record
          in json['completionHistory'] as List<dynamic>? ?? const [])
        UserCompletion.fromJson(Map<String, dynamic>.from(record as Map)),
    ];

    // Use default values when certain saved fields are missing.
    return UserProgress(
      habits: habits,
      completedToday: completed,
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      totalCompletions: (json['totalCompletions'] as num?)?.toInt() ?? 0,
      longestStreak: (json['longestStreak'] as num?)?.toInt() ?? 0,
      weeklyXp: weeklyXp.length == 7 ? weeklyXp : null,
      completionHistory: history,
      // Older saved accounts may not have any badge data yet.
      unlockedAchievementIds:
          (json['unlockedAchievementIds'] as List<dynamic>? ?? const [])
              .whereType<String>()
              .toSet(),
      lastActiveDate: _dateOnly(
        DateTime.tryParse(json['lastActiveDate'] as String? ?? '') ??
            DateTime.now(),
      ),
      isDarkMode: json['isDarkMode'] as bool? ?? false,
      textScaleFactor: (json['textScaleFactor'] as num?)?.toDouble() ?? 1.0,
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? false,
    );
  }

  // Use the default reward if the habit's XP reward is invalid.
  static int _rewardFor(Habit habit) =>
      habit.xpReward > 0 ? habit.xpReward : xpPerCompletion;

  /// Creates a completion ID using the habit ID and current date.
  static String _completionId(Habit habit, int index, DateTime now) {
    final habitId = habit.id ?? 'habit-$index';
    return '$habitId-${now.year}-${now.month}-${now.day}';
  }

  /// Returns only the date without the hours, minutes or seconds.
  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Finds the Monday of the current week for weekly resets.
  static DateTime _startOfWeek(DateTime date) =>
      DateTime(date.year, date.month, date.day - (date.weekday - 1));
}
