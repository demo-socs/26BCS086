import 'package:material_ui/material_ui.dart';

import 'models/driver_profile.dart';
import 'screens/driver_profile_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';

enum _AppStage { welcome, login, register, profile }

class LanelessApp extends StatefulWidget {
  const LanelessApp({super.key});

  @override
  State<LanelessApp> createState() => _LanelessAppState();
}

class _LanelessAppState extends State<LanelessApp> {
  _AppStage _stage = _AppStage.welcome;
  DriverProfile? _profile;

  void _openLogin() {
    setState(() => _stage = _AppStage.login);
  }

  void _openRegister() {
    setState(() => _stage = _AppStage.register);
  }

  void _openWelcome() {
    setState(() {
      _stage = _AppStage.welcome;
      _profile = null;
    });
  }

  void _completeLogin(String userLabel) {
    final isEmail = userLabel.contains('@');
    setState(() {
      _profile = DriverProfile.sample(
        fullName: isEmail ? null : userLabel,
        email: isEmail ? userLabel : null,
      );
      _stage = _AppStage.profile;
    });
  }

  void _completeRegistration(DriverProfile profile) {
    setState(() {
      _profile = profile;
      _stage = _AppStage.profile;
    });
  }

  void _updateProfile(DriverProfile updated) {
    setState(() => _profile = updated);
  }

  @override
  Widget build(BuildContext context) {
    final Widget screen = switch (_stage) {
      _AppStage.welcome => WelcomeScreen(
          key: const ValueKey('welcome'),
          onGetStarted: _openLogin,
        ),
      _AppStage.login => LoginScreen(
          key: const ValueKey('login'),
          onBack: _openWelcome,
          onCreateAccount: _openRegister,
          onLoginSuccess: _completeLogin,
        ),
      _AppStage.register => RegisterScreen(
          key: const ValueKey('register'),
          onBack: _openLogin,
          onSignIn: _openLogin,
          onRegisterSuccess: _completeRegistration,
        ),
      _AppStage.profile => DriverProfileScreen(
          key: const ValueKey('profile'),
          profile: _profile ?? DriverProfile.sample(),
          onSignOut: _openLogin,
          onProfileUpdated: _updateProfile,
        ),
    };

    return MaterialApp(
      title: 'Laneless',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: screen,
      ),
    );
  }
}
