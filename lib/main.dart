// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'aesthetic_screen.dart';
import 'auth_screen.dart';
import 'database.dart';
import 'models.dart';
import 'theme.dart';
import 'theme_prefs.dart';
import 'wardrobe_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  db = await AppDatabase.open();

  // Load the saved Light/Dark theme at startup.
  bool isDarkMode = true;

  try {
    isDarkMode = await ThemePrefs.loadThemeMode();
  } catch (e) {
    debugPrint('Could not load theme preference: $e');
  }

  runApp(
    StyleApp(initialDarkMode: isDarkMode),
  );
}

class StyleApp extends StatefulWidget {
  const StyleApp({
    super.key,
    this.initialDarkMode = true,
  });

  final bool initialDarkMode;

  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;

  late bool _isDarkMode;
  bool _savingTheme = false;

  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
  }

  // Toggle and persist the selected theme securely.
  Future<void> _toggleTheme() async {
    if (_savingTheme) return;

    final newMode = !_isDarkMode;

    setState(() => _savingTheme = true);

    try {
      await ThemePrefs.saveThemeMode(newMode);

      if (!mounted) return;

      setState(() {
        _isDarkMode = newMode;
      });
    } catch (e) {
      debugPrint('Could not save theme preference: $e');

      _messengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Could not save theme preference.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingTheme = false);
      }
    }
  }

  void _onLogin(User u) => setState(() {
    _user = u;
    _changingStyle = false;
  });

  void _onAestheticSaved(String id) => setState(() {
    _user = User(_user!.id, _user!.email, id);
    _changingStyle = false;
  });

  void _logout() => setState(() {
    _user = null;
    _changingStyle = false;
  });

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(_user?.aesthetic);

    final accent =
    a == null ? AppColors.brand : Color(a.color);

    // Which screen to show: login -> picker -> wardrobe.
    Widget screen;

    if (_user == null) {
      screen = AuthScreen(
        onLogin: _onLogin,
      );
    } else if (
    _user!.aesthetic == null || _changingStyle) {
      screen = AestheticPickerScreen(
        user: _user!,
        onSaved: _onAestheticSaved,
        onCancel: _user!.aesthetic == null
            ? null
            : () => setState(() => _changingStyle = false),
        onLogout: _logout,
      );
    } else {
      screen = WardrobeScreen(
        key: ValueKey('${_user!.id}-${_user!.aesthetic}'),
        user: _user!,
        onChangeStyle: () =>
            setState(() => _changingStyle = true),
        onLogout: _logout,

        // Light/Dark theme controls.
        isDarkMode: _isDarkMode,
        onToggleTheme: _savingTheme ? null : _toggleTheme,
      );
    }

    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messengerKey,

      // Apply the selected theme.
      theme: appTheme(
        accent,
        isDarkMode: _isDarkMode,
      ),

      // Update Android system bar colours.
      builder: (context, child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(
            value: (
                _isDarkMode
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark
            ).copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: _isDarkMode
                  ? AppColors.bg
                  : AppColors.lightBg,
              systemNavigationBarIconBrightness: _isDarkMode
                  ? Brightness.light
                  : Brightness.dark,
            ),
            child: child!,
          ),

      // Screens fade and slide in when they change.
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) =>
            FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween(
                  begin: const Offset(0, 0.03),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
        child: screen,
      ),
    );
  }
}