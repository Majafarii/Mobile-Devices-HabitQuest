enum AchievementType {
  firstQuest,
  sevenDayStreak,
  levelFive,
  thirtyDayStreak,
  hundredQuests,
  perfectWeek,
}

// Stores the progress used to check achievement badges.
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

  // Keeps track of badges the user already earned.
  final Set<AchievementType> previouslyUnlocked;
}

class AchievementEngine {
  // Checks if the user has earned a specific badge.
  static bool isUnlocked(
    AchievementType achievement,
    AchievementProgress progress,
  ) {
    // Once earned, a badge stays unlocked.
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

  // Returns all the badges the user has unlocked.
  static Set<AchievementType> unlockedAchievements(
    AchievementProgress progress,
  ) {
    return AchievementType.values
        .where((achievement) => isUnlocked(achievement, progress))
        .toSet();
  }

  // Finds badges earned since the previous check.
  static Set<AchievementType> newlyUnlocked({
    required Set<AchievementType> previouslyUnlocked,
    required AchievementProgress currentProgress,
  }) {
    final currentAchievements = unlockedAchievements(currentProgress);

    return currentAchievements.difference(previouslyUnlocked);
  }
}
