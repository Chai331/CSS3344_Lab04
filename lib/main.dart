import 'package:material_ui/material_ui.dart';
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
  var isDarkMode = true;
  try {
    isDarkMode = await ThemePrefs.loadThemeMode().timeout(
      const Duration(seconds: 5),
    );
  } catch (e) {
    debugPrint('Theme loading failed: $e');
  }
  runApp(StyleApp(initialDarkMode: isDarkMode));
}

class StyleApp extends StatefulWidget {
  const StyleApp({super.key, this.initialDarkMode = true});
  final bool initialDarkMode;
  @override
  State<StyleApp> createState() => _StyleAppState();
}

class _StyleAppState extends State<StyleApp> {
  User? _user;
  bool _changingStyle = false;
  late bool _isDarkMode;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _isDarkMode = widget.initialDarkMode;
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
  Future<void> _toggleTheme() async {
    if (_saving) return;
    _saving = true;
    final next = !_isDarkMode;
    setState(() => _isDarkMode = next);
    try {
      await ThemePrefs.saveThemeMode(next).timeout(const Duration(seconds: 5));
      debugPrint('Theme saved: ${next ? "dark" : "light"}');
    } catch (e) {
      debugPrint('Theme saving failed: $e');
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = aestheticById(_user?.aesthetic);
    final accent = a == null ? AppColors.brand : Color(a.color);
    Widget screen;
    if (_user == null) {
      screen = AuthScreen(onLogin: _onLogin, onToggleTheme: _toggleTheme);
    } else if (_user!.aesthetic == null || _changingStyle) {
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
        onChangeStyle: () => setState(() => _changingStyle = true),
        onLogout: _logout,
        onToggleTheme: _toggleTheme,
      );
    }
    return MaterialApp(
      title: 'StyleTS',
      debugShowCheckedModeBanner: false,
      theme: appTheme(accent, isDark: false),
      darkTheme: appTheme(accent, isDark: true),
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (_isDarkMode
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: _isDarkMode
                      ? AppColors.bg
                      : const Color(0xFFF6F3F8),
                  systemNavigationBarIconBrightness: _isDarkMode
                      ? Brightness.light
                      : Brightness.dark,
                ),
        child: child!,
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: screen,
      ),
    );
  }
}
