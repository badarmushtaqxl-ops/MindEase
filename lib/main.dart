// lib/main.dart
// MindEase – Flutter Mobile App (Student & Counsellor Dashboards)
// Admin Dashboard remains in the web application.

import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'config/supabase_config.dart';
import 'models/app_models.dart';
import 'screens/auth_screen.dart';
import 'screens/counsellor/counsellor_dashboard.dart';
import 'screens/onboarding_screens.dart';
import 'screens/student/student_dashboard.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!SupabaseConfig.isConfigured) {
    runApp(const MindEaseApp(isConfigured: false));
    return;
  }

  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }
  runApp(const MindEaseApp());
}

class MindEaseApp extends StatelessWidget {
  final bool isConfigured;

  const MindEaseApp({super.key, this.isConfigured = true});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MindEase',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: isConfigured
          ? const _RootRouter()
          : const _ConfigurationRequiredScreen(),
    );
  }
}

class _RootRouter extends StatefulWidget {
  const _RootRouter();

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> {
  static const _introSeenKey = 'mindease_intro_seen_v1';

  final _state = AppState();
  StreamSubscription<AuthState>? _authSubscription;
  bool _isRestoringSession = true;
  bool _introSeen = true;

  @override
  void initState() {
    super.initState();
    _authSubscription =
        Supabase.instance.client.auth.onAuthStateChange.listen((change) {
      if (change.event == AuthChangeEvent.initialSession) return;
      // Do not interrupt an in-flight login/signup or unmount AuthScreen;
      // AppState handles profile fetch, expectedRole validation, and errors.
      if (_state.isAuthenticating) return;

      if (change.event == AuthChangeEvent.signedOut) {
        _state.handleExternalSignOut();
        if (mounted && _isRestoringSession) {
          setState(() => _isRestoringSession = false);
        }
        return;
      }

      if (change.event == AuthChangeEvent.signedIn ||
          change.event == AuthChangeEvent.tokenRefreshed ||
          change.event == AuthChangeEvent.userUpdated) {
        setState(() => _isRestoringSession = true);
        _state.load().whenComplete(() {
          if (mounted) setState(() => _isRestoringSession = false);
        });
      }
    });
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    bool seen = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      seen = prefs.getBool(_introSeenKey) ?? false;
    } catch (_) {
      seen = true;
    }
    await _state.load();
    if (mounted) {
      setState(() {
        _introSeen = seen;
        _isRestoringSession = false;
      });
    }
  }

  Future<void> _markIntroSeen() async {
    setState(() => _introSeen = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_introSeenKey, true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _handleLogout() async {
    await _state.logout();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_isRestoringSession) {
      return const MindEaseLoadingScreen();
    }
    return AnimatedBuilder(
      animation: _state,
      builder: (context, _) {
        final user = _state.currentUser;
        if (user == null || !user.isActive || user.role == UserRole.admin) {
          if (!_introSeen) {
            return MindEaseTransitionScreen(onGetStarted: _markIntroSeen);
          }
          return AuthScreen(
            onAuthenticated: (_) => setState(() {}),
          );
        }

        if (user.role == UserRole.counsellor) {
          return CounsellorDashboard(
            counsellor: user,
            onLogout: _handleLogout,
          );
        }

        return StudentDashboard(
          student: user,
          onLogout: _handleLogout,
        );
      },
    );
  }
}

class _ConfigurationRequiredScreen extends StatelessWidget {
  const _ConfigurationRequiredScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCream,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_outlined,
                      size: 48, color: AppColors.teal),
                  SizedBox(height: 18),
                  Text('Connect MindEase to Supabase',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.teal)),
                  SizedBox(height: 10),
                  Text(
                    'The Supabase publishable/anon key is missing. The project URL is already configured for this MindEase project.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13, height: 1.5, color: AppColors.textMid),
                  ),
                  SizedBox(height: 16),
                  SelectableText(
                    'flutter run --dart-define=SUPABASE_URL=${SupabaseConfig.url} --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_KEY',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppColors.textDark),
                  ),
                  SizedBox(height: 12),
                  Text('Never use a service-role key in the mobile app.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 11, color: AppColors.textGray)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
