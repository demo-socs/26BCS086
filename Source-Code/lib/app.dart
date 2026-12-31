import 'package:material_ui/material_ui.dart';

import 'models/dashboard_summary.dart';
import 'models/driver_profile.dart';
import 'models/safety_notification.dart';
import 'models/vehicle_info.dart';
import 'screens/current_driving_info_screen.dart';
import 'screens/driver_profile_screen.dart';
import 'screens/following_distance_screen.dart';
import 'screens/lane_camera_screen.dart';
import 'screens/lane_score_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/safety_dashboard_screen.dart';
import 'screens/vehicle_info_screen.dart';
import 'screens/welcome_screen.dart';
import 'services/following_distance_monitor.dart';
import 'services/lane_alert_system.dart';
import 'services/lane_discipline_scorer.dart';
import 'services/voice_alert_service.dart';
import 'theme/app_theme.dart';
import 'widgets/voice_alert_controls.dart';

enum _AppStage { welcome, login, register, home }

class LanelessApp extends StatefulWidget {
  const LanelessApp({super.key});

  @override
  State<LanelessApp> createState() => _LanelessAppState();
}

class _LanelessAppState extends State<LanelessApp> {
  final VoiceAlertService _voiceAlerts = VoiceAlertService();
  final LaneDisciplineScorer _scorer = LaneDisciplineScorer();
  late final LaneAlertSystem _alertSystem;
  late final FollowingDistanceMonitor _distanceMonitor;
  _AppStage _stage = _AppStage.welcome;
  int _selectedTabIndex = 0;
  DriverProfile? _profile;
  VehicleInfo? _vehicle;

  @override
  void initState() {
    super.initState();
    _alertSystem = LaneAlertSystem(
      onAlertEmitted: (alert) {
        _voiceAlerts.speakLaneDrift(
          alert.direction,
          offsetMeters: alert.offsetMeters,
          bypassCooldown: alert.isTest,
        );
        if (!alert.isTest) {
          _scorer.recordLaneDeparture(
            alert.direction,
            offsetMeters: alert.offsetMeters,
          );
        }
      },
    );
    _distanceMonitor = FollowingDistanceMonitor(
      onUnsafeDistanceEmitted: (event) {
        _voiceAlerts.speakUnsafeDistance(
          distanceMeters: event.distanceMeters,
          speedKmh: event.speedKmh,
          headwaySeconds: event.headwaySeconds,
        );
        _scorer.recordUnsafeGap(
          distanceMeters: event.distanceMeters,
          speedKmh: event.speedKmh,
        );
      },
    );
  }

  @override
  void dispose() {
    _alertSystem.dispose();
    _distanceMonitor.dispose();
    _voiceAlerts.dispose();
    _scorer.dispose();
    super.dispose();
  }

  void _openLogin() {
    setState(() => _stage = _AppStage.login);
  }

  void _openRegister() {
    setState(() => _stage = _AppStage.register);
  }

  void _openWelcome() {
    setState(() {
      _stage = _AppStage.welcome;
      _selectedTabIndex = 0;
      _profile = null;
      _vehicle = null;
    });
  }

  void _completeLogin(String userLabel) {
    final isEmail = userLabel.contains('@');
    final profile = DriverProfile.sample(
      fullName: isEmail ? null : userLabel,
      email: isEmail ? userLabel : null,
    );
    setState(() {
      _profile = profile;
      _vehicle = VehicleInfo.sample(ownerName: profile.fullName);
      _selectedTabIndex = 0;
      _stage = _AppStage.home;
    });
  }

  void _completeRegistration(DriverProfile profile) {
    setState(() {
      _profile = profile;
      _vehicle = VehicleInfo.sample(ownerName: profile.fullName);
      _selectedTabIndex = 0;
      _stage = _AppStage.home;
    });
  }

  void _updateProfile(DriverProfile updated) {
    setState(() {
      _profile = updated;
      if (_vehicle != null) {
        _vehicle = _vehicle!.copyWith(ownerName: updated.fullName);
      }
    });
  }

  void _updateVehicle(VehicleInfo updated) {
    setState(() => _vehicle = updated);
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
      _AppStage.home => _LanelessHomeShell(
          key: const ValueKey('home'),
          selectedIndex: _selectedTabIndex,
          onTabSelected: (index) => setState(() => _selectedTabIndex = index),
          profile: _profile ?? DriverProfile.sample(),
          vehicle: _vehicle ??
              VehicleInfo.sample(ownerName: _profile?.fullName),
          onProfileUpdated: _updateProfile,
          onVehicleUpdated: _updateVehicle,
          alertSystem: _alertSystem,
          distanceMonitor: _distanceMonitor,
          voiceAlerts: _voiceAlerts,
          scorer: _scorer,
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

class _LanelessHomeShell extends StatelessWidget {
  const _LanelessHomeShell({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.profile,
    required this.vehicle,
    required this.alertSystem,
    required this.distanceMonitor,
    required this.voiceAlerts,
    required this.scorer,
    required this.onProfileUpdated,
    required this.onVehicleUpdated,
    required this.onSignOut,
  });

  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final DriverProfile profile;
  final VehicleInfo vehicle;
  final LaneAlertSystem alertSystem;
  final FollowingDistanceMonitor distanceMonitor;
  final VoiceAlertService voiceAlerts;
  final LaneDisciplineScorer scorer;
  final ValueChanged<DriverProfile> onProfileUpdated;
  final ValueChanged<VehicleInfo> onVehicleUpdated;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([
          alertSystem,
          distanceMonitor,
          voiceAlerts,
          scorer,
        ]),
        builder: (context, _) {
          final laneAlerts = alertSystem.history
              .where((item) => !item.isTest)
              .take(2)
              .map(
                (item) => SafetyAlert(
                  id: item.id,
                  title: item.headline,
                  location: 'Live Lane Monitor',
                  timeAgo: item.formattedTime,
                  severity: AlertSeverity.warning,
                ),
              );
          final gapAlerts = distanceMonitor.history.take(2).map(
                (item) => SafetyAlert(
                  id: item.id,
                  title: item.title,
                  location: 'Safe Gap Monitor',
                  timeAgo: item.formattedTime,
                  severity: AlertSeverity.warning,
                ),
              );
          final liveAlerts = [...gapAlerts, ...laneAlerts];
          final notifications = buildSafetyNotifications(
            alertSystem: alertSystem,
            distanceMonitor: distanceMonitor,
            voiceAlerts: voiceAlerts,
          );
          final laneStatusLabel =
              alertSystem.currentLevel == DriftWarningLevel.safe
                  ? 'IN LANE'
                  : '${alertSystem.currentLevel.badgeLabel} ${alertSystem.currentDirection.shortLabel}';
          final activeVoiceAlert = voiceAlerts.activeSpokenAlert;

          return Stack(
            children: [
              IndexedStack(
                index: selectedIndex,
                children: [
                  SafetyDashboardScreen(
                    profile: profile,
                    vehicle: vehicle,
                    liveAlerts: liveAlerts,
                    speedKmh: distanceMonitor.speedKmh,
                    laneStatusLabel: laneStatusLabel,
                    gapStatusLabel: distanceMonitor.safetyLevel.badgeLabel,
                    notificationCount: notifications.length,
                    liveSafetyScore: scorer.overallScore,
                    scoreGradeLabel:
                        'Grade ${scorer.grade.code} • ${scorer.grade.label}',
                    onSignOut: onSignOut,
                    onOpenCamera: () => onTabSelected(1),
                    onOpenScoreBreakdown: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => LaneScoreScreen(scorer: scorer),
                        ),
                      );
                    },
                    onOpenDrivingInfo: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CurrentDrivingInfoScreen(
                            vehicle: vehicle,
                            alertSystem: alertSystem,
                            distanceMonitor: distanceMonitor,
                            voiceAlerts: voiceAlerts,
                            onOpenCamera: () => onTabSelected(1),
                            onOpenGapMonitor: () => onTabSelected(2),
                          ),
                        ),
                      );
                    },
                    onOpenVoiceSettings: () =>
                        showVoiceAlertSettingsSheet(context, voiceAlerts),
                    onOpenProfile: () => onTabSelected(3),
                    onOpenVehicle: () => onTabSelected(4),
                  ),
                  LaneCameraScreen(
                    isActive: selectedIndex == 1,
                    alertSystem: alertSystem,
                  ),
                  FollowingDistanceScreen(
                    monitor: distanceMonitor,
                  ),
                  DriverProfileScreen(
                    profile: profile,
                    onSignOut: onSignOut,
                    onProfileUpdated: onProfileUpdated,
                  ),
                  VehicleInfoScreen(
                    vehicle: vehicle,
                    onSignOut: onSignOut,
                    onVehicleUpdated: onVehicleUpdated,
                  ),
                ],
              ),
              if (activeVoiceAlert != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: VoiceAlertBanner(
                    alert: activeVoiceAlert,
                    onStop: voiceAlerts.stop,
                  ),
                ),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            selectedIcon: Icon(Icons.videocam_rounded),
            label: 'Camera',
          ),
          NavigationDestination(
            icon: Icon(Icons.straighten_outlined),
            selectedIcon: Icon(Icons.straighten_rounded),
            label: 'Gap',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_car_outlined),
            selectedIcon: Icon(Icons.directions_car_rounded),
            label: 'Vehicle',
          ),
        ],
      ),
    );
  }
}
