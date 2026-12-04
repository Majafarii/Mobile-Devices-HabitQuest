enum AchievementType {
  firstQuest,
  sevenDayStreak,
  levelFive,
  thirtyDayStreak,
  hundredQuests,
  perfectWeek,
}

class AchievementProgress {
  const AchievementProgress({
    required this.totalCompletions,
    required this.level,
    required this.longestStreak,
    required this.hasPerfectWeek,
    this.previouslyUnlocked = const <AchievementType>{},
  });

  final int totalCompletions;
  final int level;
  final int longestStreak;
  final bool hasPerfectWeek;

  // Badges that were already earned and saved.
  final Set<AchievementType> previouslyUnlocked;
}

class AchievementEngine {
  // Checks whether a badge has been earned.
  static bool isUnlocked(
    AchievementType achievement,
    AchievementProgress progress,
  ) {
    // Earned badges stay unlocked.
    if (progress.previouslyUnlocked.contains(achievement)) {
      return true;
    }

    switch (achievement) {
      case AchievementType.firstQuest:
        return progress.totalCompletions >= 1;

      case AchievementType.sevenDayStreak:
        return progress.longestStreak >= 7;

      case AchievementType.levelFive:
        return progress.level >= 5;

      case AchievementType.thirtyDayStreak:
        return progress.longestStreak >= 30;

      case AchievementType.hundredQuests:
        return progress.totalCompletions >= 100;

      case AchievementType.perfectWeek:
        return progress.hasPerfectWeek;
    }
  }

  // Gets every badge the user has unlocked.
  static Set<AchievementType> unlockedAchievements(
    AchievementProgress progress,
  ) {
    return AchievementType.values
        .where((achievement) => isUnlocked(achievement, progress))
        .toSet();
  }

  // Finds badges earned since the last check.
  static Set<AchievementType> newlyUnlocked({
    required Set<AchievementType> previouslyUnlocked,
    required AchievementProgress currentProgress,
  }) {
    final currentAchievements = unlockedAchievements(currentProgress);

    return currentAchievements.difference(previouslyUnlocked);
  }
}
