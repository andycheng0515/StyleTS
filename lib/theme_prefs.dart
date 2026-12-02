import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the user's theme preference securely.
/// On Android, encryption is backed by Android Keystore.
class ThemePrefs {
  static const FlutterSecureStorage _storage =
  FlutterSecureStorage();

  static const String _themeKey = 'app_theme_mode';

  /// Loads the saved theme.
  /// Returns true for dark mode and false for light mode.
  /// Dark mode is used by default.
  static Future<bool> loadThemeMode() async {
    final String? value = await _storage.read(
      key: _themeKey,
    );

    return value != 'light';
  }

  /// Saves the selected theme as an encrypted key-value pair.
  static Future<void> saveThemeMode(bool isDarkMode) async {
    await _storage.write(
      key: _themeKey,
      value: isDarkMode ? 'dark' : 'light',
    );
  }
}