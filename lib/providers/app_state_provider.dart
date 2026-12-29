import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';

/// Holds global app state: active theme mode and authenticated user profile.
class AppStateProvider extends ChangeNotifier {
  AppStateProvider({AuthService? authService})
      : _authService = authService ?? AuthService();

  final AuthService _authService;

  ThemeMode _themeMode = ThemeMode.light;
  UserModel? _currentUser;
  bool _isLoadingUser = false;
  StreamSubscription<UserModel?>? _profileSubscription;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  UserModel? get currentUser => _currentUser;
  bool get isLoadingUser => _isLoadingUser;

  /// Toggles between Light and Dark themes.
  void toggleTheme() {
    _themeMode =
        _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  /// Explicitly updates the active [ThemeMode].
  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  /// Sets the current user profile directly.
  void setCurrentUser(UserModel? user) {
    _currentUser = user;
    notifyListeners();
  }

  /// Subscribes to live profile updates for [uid] from Firestore.
  void bindUser(String uid) {
    if (_currentUser?.uid == uid && _profileSubscription != null) {
      return;
    }

    _profileSubscription?.cancel();
    _isLoadingUser = true;
    notifyListeners();

    _profileSubscription = _authService.userProfileStream(uid).listen(
      (user) {
        _currentUser = user;
        _isLoadingUser = false;
        notifyListeners();
      },
      onError: (_) {
        _isLoadingUser = false;
        notifyListeners();
      },
    );
  }

  /// Clears user state and cancels active profile listeners on sign-out.
  void clearUser() {
    _profileSubscription?.cancel();
    _profileSubscription = null;
    _currentUser = null;
    _isLoadingUser = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }
}
