import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:habitquest/services/user_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late UserDataService service;
  late SharedPreferences prefs;

  // Use a fixed date so the tests give consistent results.
  final now = DateTime(2026, 12, 4);

  // Start with empty local storage before each test.
  // Mock data is used so actual saved user data is not affected.
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    service = UserDataService(prefs);
  });

  group('UserDataService', () {
    // Check that a new account starts with default habits and zero XP.
    test('Creates and persists progress for a new account', () async {
      final progress = await service.load('alice', now: now);

      expect(progress.habits, isNotEmpty);
      expect(progress.totalXp, 0);

      // Make sure the account was saved using its own storage key.
      expect(prefs.containsKey('user.alice.progress'), isTrue);
    });

    // Check that saved progress can be loaded by a new service object.
    test('Restores progress through a new service instance', () async {
      final progress = await service.load('alice', now: now);

      // Complete the first habit and save the updated progress.
      progress.setCompletion(0, true, now);
      await service.save('alice', progress);

      final newService = await UserDataService.create();
      final restored = await newService.load('alice', now: now);

      // The XP and completion status should remain the same.
      expect(restored.totalXp, progress.totalXp);
      expect(restored.completedToday[0], isTrue);
    });

    // Check that the user's settings are saved and loaded correctly.
    test('Persists accessibility and notification preferences', () async {
      final progress = await service.load('alice', now: now);

      progress.isDarkMode = true;
      progress.textScaleFactor = 1.2;
      progress.notificationsEnabled = true;

      await service.save('alice', progress);

      final restored = await service.load('alice', now: now);

      expect(restored.isDarkMode, isTrue);
      expect(restored.textScaleFactor, 1.2);
      expect(restored.notificationsEnabled, isTrue);
    });

    // Check that daily completion statuses reset on a new day.
    test('Persists daily reset after loading on a new day', () async {
      final progress = await service.load('alice', now: now);

      progress.setCompletion(0, true, now);
      await service.save('alice', progress);

      // Simulate opening the app on the following day.
      final tomorrow = now.add(const Duration(days: 1));
      final restored = await service.load('alice', now: tomorrow);

      // Daily completions should reset, but total XP should stay the same.
      expect(restored.completedToday[0], isFalse);
      expect(restored.totalXp, progress.totalXp);

      // Load the data again to check that the reset was saved.
      final savedAgain = await service.load('alice', now: tomorrow);

      expect(savedAgain.completedToday[0], isFalse);
      expect(savedAgain.lastActiveDate, tomorrow);
    });

    // Check how the storage service handles invalid JSON data.
    test('Rejects corrupted JSON without overwriting saved data', () async {
      const key = 'user.alice.progress';
      const corruptedData = 'invalid-json';

      // Manually save an invalid JSON string for testing.
      await prefs.setString(key, corruptedData);

      // Loading invalid JSON should throw a FormatException.
      await expectLater(
        service.load('alice', now: now),
        throwsA(isA<FormatException>()),
      );

      // Make sure the original saved data was not overwritten.
      expect(prefs.getString(key), corruptedData);
    });
  });
}
