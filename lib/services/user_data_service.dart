import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_progress.dart';

/// Saves and loads each user's progress using SharedPreferences.
/// Each account has its own key so user data does not get mixed up.
class UserDataService {
  UserDataService(this._prefs);

  final SharedPreferences _prefs;

  /// Waits for SharedPreferences to initialize before creating
  /// the UserDataService object.
  static Future<UserDataService> create() async =>
      UserDataService(await SharedPreferences.getInstance());

  // Creates a separate storage key using the user's username.
  static String _keyFor(String username) => 'user.$username.progress';

  /// Loads the user's saved progress from local storage.
  /// If the user is new, create and save their starter data.
  Future<UserProgress> load(String username, {DateTime? now}) async {
    final current = now ?? DateTime.now();

    // Retrieve the saved JSON string using the user's storage key.
    final raw = _prefs.getString(_keyFor(username));

    // If nothing has been saved yet, create progress for a new account.
    if (raw == null) {
      final progress = UserProgress.newAccount(current);
      await save(username, progress);
      return progress;
    }

    // Decode the JSON string into a map and use it
    // to create a UserProgress object.
    final progress = UserProgress.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );

    // Check if daily or weekly progress needs to reset.
    // Save the updated progress if a reset was made.
    if (progress.rollOver(current)) {
      await save(username, progress);
    }

    return progress;
  }

  /// Saves the user's habits, XP, streaks and settings locally
  /// so they can be loaded when the app is opened again.
  Future<void> save(String username, UserProgress progress) async {
    // Convert the progress object into a JSON string.
    final encoded = jsonEncode(progress.toJson());

    // Save the string using the account's storage key.
    final success = await _prefs.setString(_keyFor(username), encoded);

    // Throw an error if SharedPreferences fails to save the data.
    if (!success) {
      throw StateError('Failed to save user progress.');
    }
  }
}
