import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_progress.dart';

/// Loads and saves each account's UserProgress under its own
/// storage key, ensuring that quests, XP, and preferences
/// remain separate between user accounts.
class UserDataService {
  UserDataService(this._prefs);

  final SharedPreferences _prefs;

  /// Initializes SharedPreferences asynchronously before
  /// creating the account persistence service.
  static Future<UserDataService> create() async =>
      UserDataService(await SharedPreferences.getInstance());

  /// Generates an account-specific storage key to prevent
  /// progress from mixing between different users.
  static String _keyFor(String username) => 'user.$username.progress';

  /// Restores saved progress or creates starter data for a new
  /// account. Applies any required daily and weekly resets.
  Future<UserProgress> load(String username, {DateTime? now}) async {
    final current = now ?? DateTime.now();
    final raw = _prefs.getString(_keyFor(username));

    // Initialize starter progress only when no saved
    // data exists for this account.
    if (raw == null) {
      final progress = UserProgress.newAccount(current);
      await save(username, progress);
      return progress;
    }

    // Deserialize the stored JSON into the UserProgress model.
    final progress = UserProgress.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
    );

    // Apply daily and weekly resets and persist any changes
    // so outdated completion records are not restored later.
    if (progress.rollOver(current)) {
      await save(username, progress);
    }

    return progress;
  }

  /// Serializes and persists account progress using
  /// SharedPreferences.
  ///
  /// Throws an error if the storage operation fails,
  /// allowing the calling application to handle the failure.
  Future<void> save(String username, UserProgress progress) async {
    final encoded = jsonEncode(progress.toJson());

    final success = await _prefs.setString(_keyFor(username), encoded);

    // Detect unsuccessful writes instead of silently
    // assuming that progress was saved.
    if (!success) {
      throw StateError('Failed to save user progress.');
    }
  }
}
