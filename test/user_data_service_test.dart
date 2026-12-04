import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:habitquest/services/user_data_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late UserDataService service;
  late SharedPreferences prefs;

  final now = DateTime(2026, 12, 4);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    service = UserDataService(prefs);
  });

  group('UserDataService', () {
    test('Creates and persists progress for a new account', () async {
      final progress = await service.load('alice', now: now);

      expect(progress.habits, isNotEmpty);
      expect(progress.totalXp, 0);
      expect(prefs.containsKey('user.alice.progress'), isTrue);
    });

    test('Restores progress through a new service instance', () async {
      final progress = await service.load('alice', now: now);

      progress.setCompletion(0, true, now);
      await service.save('alice', progress);

      final newService = await UserDataService.create();
      final restored = await newService.load('alice', now: now);

      expect(restored.totalXp, progress.totalXp);
      expect(restored.completedToday[0], isTrue);
    });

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

    test('Persists daily reset after loading on a new day', () async {
      final progress = await service.load('alice', now: now);

      progress.setCompletion(0, true, now);
      await service.save('alice', progress);

      final tomorrow = now.add(const Duration(days: 1));
      final restored = await service.load('alice', now: tomorrow);

      expect(restored.completedToday[0], isFalse);
      expect(restored.totalXp, progress.totalXp);

      final savedAgain = await service.load('alice', now: tomorrow);

      expect(savedAgain.completedToday[0], isFalse);
      expect(savedAgain.lastActiveDate, tomorrow);
    });

    test('Rejects corrupted JSON without overwriting saved data', () async {
      const key = 'user.alice.progress';
      const corruptedData = 'invalid-json';

      await prefs.setString(key, corruptedData);

      await expectLater(
        service.load('alice', now: now),
        throwsA(isA<FormatException>()),
      );

      expect(prefs.getString(key), corruptedData);
    });
  });
}
