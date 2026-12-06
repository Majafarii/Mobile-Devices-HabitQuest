import 'package:flutter/material.dart';

import 'models/user_account.dart';
import 'models/user_progress.dart';
import 'screens/app_shell.dart';
import 'screens/auth_screen.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/user_data_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set up notifications before the app starts. If this fails the app
  // should still open, we just won't have reminders.
  try {
    await NotificationService.instance.init();
  } catch (error) {
    debugPrint('Notification setup failed: $error');
  }

  runApp(const HabitQuestApp());
}

/// Main widget that manages the signed-in user,
/// their saved progress and application settings.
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

  // Tracks whether the app is loading or has a loading error.
  bool _isLoading = true;
  String? _loadingError;

  // Allows us to display SnackBars from the main app widget.
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();

    // Load the saved user data when the app first starts.
    _initialize();
  }

  /// Sets up the services and loads the previously signed-in user.
  Future<void> _initialize() async {
    setState(() {
      _isLoading = true;
      _loadingError = null;
    });

    try {
      final authService = await AuthService.create();
      final dataService = await UserDataService.create();
      final account = authService.restoreSession();

      // Only load saved progress if there is a signed-in account.
      final progress = account == null
          ? null
          : await dataService.load(account.username);

      // Make sure the widget still exists after waiting for the data.
      if (!mounted) return;

      // Update the state once the saved data has been loaded.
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

      // Stop loading and show an error if the data could not be loaded.
      setState(() {
        _isLoading = false;
        _loadingError = 'Unable to load your saved data. Please try again.';
      });
    }
  }

  /// Loads the user's saved progress after they sign in.
  Future<void> _handleSignedIn(UserAccount account) async {
    try {
      final progress = await _dataService!.load(account.username);

      if (!mounted) return;

      // Rebuild the UI with the signed-in user's own data.
      setState(() {
        _account = account;
        _progress = progress;
      });
    } catch (error) {
      debugPrint('Failed to load account progress: $error');

      if (!mounted) return;

      _showError('Unable to load your account progress. Please try again.');

      // Pass the error back to the sign-in screen.
      rethrow;
    }
  }

  /// Signs the user out and returns them to the login screen.
  Future<void> _handleSignOut() async {
    try {
      await _authService!.signOut();

      if (!mounted) return;

      // Clear the current account from state, not from local storage.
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

  /// Saves the current user's progress when their habits,
  /// XP or settings change.
  Future<void> _saveProgress() async {
    final account = _account;
    final progress = _progress;

    // There is nothing to save if no account is signed in.
    if (account == null || progress == null) return;

    try {
      // Wait for UserDataService to finish saving the data.
      await _dataService!.save(account.username, progress);
    } catch (error) {
      debugPrint('Failed to save account progress: $error');

      // Only show the error if the same user is still signed in.
      if (!mounted || _account?.username != account.username) {
        return;
      }

      _showError('Unable to save your progress. Your changes may not persist.');
    }
  }

  /// Shows an error message to the user using a SnackBar.
  void _showError(String message) {
    _messengerKey.currentState?.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final progress = _progress;

    // Use default settings if no user is signed in.
    final isDarkMode = progress?.isDarkMode ?? false;
    final textScaleFactor = progress?.textScaleFactor ?? 1.0;

    return MaterialApp(
      title: 'HabitQuest',
      scaffoldMessengerKey: _messengerKey,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // Apply the user's saved text size to every screen.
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

  /// Decides which screen to display based on the current app state.
  Widget _buildHome() {
    // Display a loading indicator while waiting for saved data.
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Show an error and a retry button if loading fails.
    // This prevents the app from staying on the loading screen.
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

    // Show the login screen if no account is active.
    if (account == null || progress == null) {
      return AuthScreen(
        authService: _authService!,
        onSignedIn: _handleSignedIn,
      );
    }

    return AppShell(
      // Use a different widget key for each account so that
      // widget state is not reused when switching users.
      key: ValueKey(account.username),
      account: account,
      progress: progress,
      onProgressChanged: _saveProgress,
      onSignOut: _handleSignOut,

      // Update the theme using setState and save the new setting.
      onDarkModeChanged: (isDarkMode) {
        setState(() => progress.isDarkMode = isDarkMode);
        _saveProgress();
      },

      // Update and save the user's preferred text size.
      onTextScaleFactorChanged: (textScaleFactor) {
        setState(() => progress.textScaleFactor = textScaleFactor);
        _saveProgress();
      },
    );
  }
}
