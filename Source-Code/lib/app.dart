import 'package:material_ui/material_ui.dart';

import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/welcome_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/laneless_logo.dart';

enum _AppStage { welcome, login, register, ready }

class LanelessApp extends StatefulWidget {
  const LanelessApp({super.key});

  @override
  State<LanelessApp> createState() => _LanelessAppState();
}

class _LanelessAppState extends State<LanelessApp> {
  _AppStage _stage = _AppStage.welcome;
  String? _userLabel;

  void _openLogin() {
    setState(() => _stage = _AppStage.login);
  }

  void _openRegister() {
    setState(() => _stage = _AppStage.register);
  }

  void _openWelcome() {
    setState(() {
      _stage = _AppStage.welcome;
      _userLabel = null;
    });
  }

  void _completeLogin(String userLabel) {
    setState(() {
      _userLabel = userLabel;
      _stage = _AppStage.ready;
    });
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
          onRegisterSuccess: _completeLogin,
        ),
      _AppStage.ready => _GettingStartedReadyScreen(
          key: const ValueKey('ready'),
          userLabel: _userLabel ?? 'Driver',
          onSignOut: _openLogin,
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

class _GettingStartedReadyScreen extends StatelessWidget {
  const _GettingStartedReadyScreen({
    super.key,
    required this.userLabel,
    required this.onSignOut,
  });

  final String userLabel;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Laneless',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: const Text('Sign out'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LanelessLogo(size: 72),
                const SizedBox(height: 20),
                Text(
                  'Welcome, $userLabel',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Safety assistant dashboard goes here.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
