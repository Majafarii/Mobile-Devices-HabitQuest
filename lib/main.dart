import 'package:flutter/material.dart';

import 'models/user_account.dart';
import 'models/user_progress.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'services/user_data_service.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const HabitQuestApp());
}

/// Application entry point responsible for authentication,
/// account-specific progress, and global application settings.
class HabitQuestApp extends StatefulWidget {
  const HabitQuestApp({super.key});

  @override
  State<HabitQuestApp> createState() => _HabitQuestAppState();
}

class _HabitQuestAppState extends State<HabitQuestApp> {
  AuthService? _authService;
  UserDataService? _dataService;
  UserAccount? _account;
  UserProgress? _progress;

  bool _isLoading = true;
  String? _loadingError;

  // Allows storage errors to be displayed from the root widget.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  /// Initializes the application services and restores the
  /// remembered account and its saved progress.
  Future<void> _initialize() async {
    setState(() {
      _isLoading = true;
      _loadingError = null;
    });

    try {
      final authService = await AuthService.create();
      final dataService = await UserDataService.create();
      final account = authService.restoreSession();

      // Only restore progress when an active account exists.
      final progress = account == null
          ? null
          : await dataService.load(account.username);

      if (!mounted) return;

      setState(() {
        _authService = authService;
        _dataService = dataService;
        _account = account;
        _progress = progress;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('Failed to initialize HabitQuest: $error');

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _loadingError = 'Unable to load your saved data. Please try again.';
      });
    }
  }

  /// Loads the signed-in account's progress before opening
  /// the main application.
  Future<void> _handleSignedIn(UserAccount account) async {
    try {
      final progress = await _dataService!.load(account.username);

      if (!mounted) return;

      setState(() {
        _account = account;
        _progress = progress;
      });
    } catch (error) {
      debugPrint('Failed to load account progress: $error');

      if (!mounted) return;

      _showError('Unable to load your account progress. Please try again.');

      rethrow;
    }
  }

  /// Clears the active session and returns to the login screen.
  Future<void> _handleSignOut() async {
    try {
      await _authService!.signOut();

      if (!mounted) return;

      setState(() {
        _account = null;
        _progress = null;
      });
    } catch (error) {
      debugPrint('Failed to sign out: $error');

      if (!mounted) return;

      _showError('Unable to sign out. Please try again.');
    }
  }

  /// Persists the active account's progress whenever quests,
  /// XP, or application preferences change.
  Future<void> _saveProgress() async {
    final account = _account;
    final progress = _progress;

    if (account == null || progress == null) return;

    try {
      await _dataService!.save(account.username, progress);
    } catch (error) {
      debugPrint('Failed to save account progress: $error');

      if (!mounted || _account?.username != account.username) {
        return;
      }

      _showError('Unable to save your progress. Your changes may not persist.');
    }
  }

  /// Displays a user-friendly error without exposing
  /// internal exception details.
  void _showError(String message) {
    _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;
    final isDarkMode = progress?.isDarkMode ?? false;
    final textScaleFactor = progress?.textScaleFactor ?? 1.0;

    return MaterialApp(
      title: 'HabitQuest',
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // Apply the account's saved accessibility preference
      // throughout the entire application.
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(textScaleFactor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },

      home: _buildHome(),
    );
  }

  /// Selects the appropriate screen based on initialization
  /// status and whether an account is currently active.
  Widget _buildHome() {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Provide a retry option instead of leaving the user
    // stuck on a loading screen after a storage failure.
    if (_loadingError != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 16),
                Text(_loadingError!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _initialize,
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final account = _account;
    final progress = _progress;

    if (account == null || progress == null) {
      return AuthScreen(
        authService: _authService!,
        onSignedIn: _handleSignedIn,
      );
    }

    return AppShell(
      // A unique key prevents widget state from carrying
      // over when switching between user accounts.
      key: ValueKey(account.username),
      account: account,
      progress: progress,
      onProgressChanged: _saveProgress,
      onSignOut: _handleSignOut,

      // Update the interface immediately and persist
      // the account's theme preference.
      onDarkModeChanged: (isDarkMode) {
        setState(() => progress.isDarkMode = isDarkMode);
        _saveProgress();
      },

      // Preserve accessibility settings across restarts.
      onTextScaleFactorChanged: (textScaleFactor) {
        setState(() => progress.textScaleFactor = textScaleFactor);
        _saveProgress();
      },
    );
  }
}
