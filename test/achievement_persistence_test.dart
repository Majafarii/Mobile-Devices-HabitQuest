import 'package:flutter_test/flutter_test.dart';
import 'package:habitquest/models/user_progress.dart';
import 'package:habitquest/services/achievement_engine.dart';

void main() {
  group('Achievement Persistence Tests', () {
    test('new accounts start with no saved badges', () {
      final progress = UserProgress.newAccount(DateTime(2026, 12, 4));

      expect(progress.unlockedAchievementIds, isEmpty);
    });

    test('earned badges are saved and restored', () {
      final progress = UserProgress.newAccount(DateTime(2026, 12, 4));

      progress.unlockedAchievementIds.addAll({
        AchievementType.firstQuest.name,
        AchievementType.perfectWeek.name,
      });

      final restored = UserProgress.fromJson(progress.toJson());

      expect(restored.unlockedAchievementIds, {
        AchievementType.firstQuest.name,
        AchievementType.perfectWeek.name,
      });
    });

    test('older saved accounts can still load', () {
      final progress = UserProgress.newAccount(DateTime(2026, 12, 4));

      final oldData = progress.toJson();
      oldData.remove('unlockedAchievementIds');

      final restored = UserProgress.fromJson(oldData);

      expect(restored.unlockedAchievementIds, isEmpty);
      expect(restored.habits.length, progress.habits.length);
    });

    test('First Quest stays unlocked if progress changes', () {
      const current = AchievementProgress(
        totalCompletions: 0,
        level: 1,
        longestStreak: 0,
        hasPerfectWeek: false,
        previouslyUnlocked: {AchievementType.firstQuest},
      );

      expect(
        AchievementEngine.isUnlocked(AchievementType.firstQuest, current),
        true,
      );
    });

    test('streak badges stay unlocked after a streak breaks', () {
      const current = AchievementProgress(
        totalCompletions: 0,
        level: 1,
        longestStreak: 0,
        hasPerfectWeek: false,
        previouslyUnlocked: {
          AchievementType.sevenDayStreak,
          AchievementType.thirtyDayStreak,
        },
      );

      final unlocked = AchievementEngine.unlockedAchievements(current);

      expect(unlocked.contains(AchievementType.sevenDayStreak), true);

      expect(unlocked.contains(AchievementType.thirtyDayStreak), true);
    });

    test('Perfect Week stays unlocked after a new week', () {
      const current = AchievementProgress(
        totalCompletions: 0,
        level: 1,
        longestStreak: 0,
        hasPerfectWeek: false,
        previouslyUnlocked: {AchievementType.perfectWeek},
      );

      expect(
        AchievementEngine.isUnlocked(AchievementType.perfectWeek, current),
        true,
      );
    });

    test('saved badges remain unlocked after JSON reload', () {
      final progress = UserProgress.newAccount(DateTime(2026, 12, 4));

      progress.unlockedAchievementIds.add(AchievementType.perfectWeek.name);

      // Simulates saving and reopening an account.
      final restored = UserProgress.fromJson(progress.toJson());

      final savedTypes = AchievementType.values
          .where((type) => restored.unlockedAchievementIds.contains(type.name))
          .toSet();

      final current = AchievementProgress(
        totalCompletions: 0,
        level: 1,
        longestStreak: 0,
        hasPerfectWeek: false,
        previouslyUnlocked: savedTypes,
      );

      expect(
        AchievementEngine.isUnlocked(AchievementType.perfectWeek, current),
        true,
      );
    });

    test('different accounts keep separate badges', () {
      final firstAccount = UserProgress.newAccount(DateTime(2026, 12, 4));

      final secondAccount = UserProgress.newAccount(DateTime(2026, 12, 4));

      firstAccount.unlockedAchievementIds.add(AchievementType.firstQuest.name);

      expect(secondAccount.unlockedAchievementIds, isEmpty);
    });
  });
}
