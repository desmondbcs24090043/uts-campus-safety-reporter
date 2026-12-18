// Student LIVE app (also the default lib/main.dart entry point).
// Real Supabase: login/session, Dashboard + My Reports, report Details with
// private photos/video, Report an Issue (camera/gallery, GPS, map, upload),
// Campus Feed with "I also noticed", comments and Helpful, Notifications.
// Run: flutter run -d chrome -t lib/live_student_main.dart
//      --dart-define-from-file=env.json
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import 'core/supabase_config.dart';
import 'data/models/user_role.dart';
import 'data/repositories/incident_report_repository.dart';
import 'data/repositories/notification_repository.dart';
import 'data/repositories/profile_repository.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'features/auth/presentation/auth_cubit.dart';
import 'features/auth/presentation/auth_state.dart';
import 'features/auth/presentation/login_page.dart';
import 'features/live/live_backend.dart';
import 'features/offline/device_notifier.dart';
import 'features/offline/network_status.dart';
import 'features/offline/offline_cache.dart';
import 'features/offline/offline_drafts.dart';
import 'features/reports/data/supabase_reports_adapter.dart';
import 'features/reports/presentation/reports_bloc.dart';
import 'features/reports/presentation/reports_event.dart';
import 'preview/app_appearance.dart';
import 'preview/notification_preference.dart';
import 'preview/preview_theme.dart';
import 'preview_integrated/preview_app_integrated.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppAppearance.restore();
  await NotificationPreference.restore();

  // A valid local configuration must be supplied at run/build time.
  if (!SupabaseConfig.isConfigured ||
      SupabaseConfig.url.contains('YOUR-') ||
      SupabaseConfig.publishableKey.contains('xxx_or_legacy') ||
      SupabaseConfig.publishableKey.contains('your-real-public-key')) {
    runApp(
      const _StartupMessage(
        'Supabase is not configured.\n\nFill your local env.json with the '
        'team Project URL and publishable key, then run with '
        '--dart-define-from-file=env.json.\n\nDo not use a secret or service_role key.',
      ),
    );
    return;
  }

  try {
    await SupabaseConfig.initialize();
  } catch (_) {
    runApp(
      const _StartupMessage(
        'Unable to initialise Supabase. Check the local configuration '
        'and your network connection.',
      ),
    );
    return;
  }

  runApp(
    BlocProvider<AuthCubit>(
      create: (_) => _LiveStudentAuthCubit()..restoreSession(),
      child: const _LiveStudentGate(),
    ),
  );
}

class _LiveStudentAuthCubit extends AuthCubit {
  _LiveStudentAuthCubit() : super(SupabaseAuthRepository());

  Future<void> restoreSession() async {
    final auth = Supabase.instance.client.auth;
    if (auth.currentUser == null) return;
    emit(const AuthLoading());
    try {
      final role = await ProfileRepository().fetchMyRole();
      if (role == UserRole.student) {
        emit(const AuthAuthenticated(role: 'student'));
      } else {
        await auth.signOut();
        emit(
          const AuthUnauthenticated(
            message: 'Staff accounts must use the Web Admin portal.',
          ),
        );
      }
    } catch (_) {
      // A failed role check never grants access to student reports, with one
      // exception (Member 5): offline, the SAME student whose role was last
      // confirmed online may open the app with their own cached data.
      final user = auth.currentUser;
      if (user != null &&
          await ConnectivityNetworkStatus().isOffline() &&
          await OfflineCache.isRememberedStudent(user.id)) {
        emit(const AuthAuthenticated(role: 'student'));
        return;
      }
      emit(const AuthUnauthenticated());
    }
  }

  @override
  Future<void> signOut() async {
    // Forget this student's cached reports/notifications on this device.
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid != null) await OfflineCache.clearUser(uid);
    await super.signOut();
  }
}

class _LiveStudentGate extends StatelessWidget {
  const _LiveStudentGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthAuthenticated && state.role == 'student') {
          final uid = Supabase.instance.client.auth.currentUser?.id;
          // A new key per student: nothing from one session leaks into the
          // next one on the same device.
          return _StudentSession(key: ValueKey(uid));
        }
        return MaterialApp(
          title: 'Campus Safety Reporter - Student',
          debugShowCheckedModeBanner: false,
          theme: buildPreviewTheme(dark: false),
          darkTheme: buildPreviewTheme(dark: true),
          themeMode: AppAppearance.isDark ? ThemeMode.dark : ThemeMode.light,
          home: const LoginPage(demoMode: false),
        );
      },
    );
  }
}

/// One signed-in student's session: repositories, offline drafts, and phone
/// notifications (Member 5) are created once and stopped on sign-out.
class _StudentSession extends StatefulWidget {
  const _StudentSession({super.key});

  @override
  State<_StudentSession> createState() => _StudentSessionState();
}

class _StudentSessionState extends State<_StudentSession> {
  final _auth = Supabase.instance.client.auth;
  final _reports = IncidentReportRepository();
  final _notifications = NotificationRepository();
  final _network = ConnectivityNetworkStatus();
  final _notifier = DeviceNotifier();
  late final _drafts = OfflineDrafts(
    currentUserId: () => _auth.currentUser?.id,
    reports: _reports,
  );
  late final _live = LiveBackend(
    reports: _reports,
    notifications: _notifications,
    network: _network,
    drafts: _drafts,
  );

  StreamSubscription<bool>? _onlineSub;

  @override
  void initState() {
    super.initState();
    final uid = _auth.currentUser?.id;
    // Role confirmed (login or restored session): allow offline start later.
    if (uid != null) OfflineCache.rememberStudent(uid);
    _startAlerts();
    // If the app was opened without a connection, the live notifications
    // stream could not connect: start it again once the phone is back online.
    _onlineSub = _network.onlineChanges.listen(
      (online) {
        if (online && mounted) _startAlerts();
      },
      onError: (_) {},
    );
    // Settings > Notifications turns phone pop-up alerts on or off.
    NotificationPreference.enabled.addListener(_onPreferenceChanged);
  }

  void _startAlerts() {
    if (NotificationPreference.enabled.value) {
      _notifier.start(_notifications.watchMine());
    }
  }

  void _onPreferenceChanged() {
    if (!mounted) return;
    if (NotificationPreference.enabled.value) {
      _startAlerts();
    } else {
      _notifier.stop();
    }
  }

  @override
  void dispose() {
    NotificationPreference.enabled.removeListener(_onPreferenceChanged);
    _onlineSub?.cancel();
    _notifier.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReportsBloc>(
      create: (_) => ReportsBloc(
        SupabaseReportsAdapter(
          _reports,
          currentUserId: () => _auth.currentUser?.id,
        ),
        onlineChanges: _network.onlineChanges,
        beforeLoad: _drafts.sendPending,
      )..add(const ReportsRequested()),
      child: CampusSafetyIntegratedPreviewApp(
        reportDetailsBuilder: (reportId) => LiveStudentReportDetailsPage(
          reportId: reportId,
          repository: _reports,
          currentUserId: () => _auth.currentUser?.id,
          identityChanges: _auth.onAuthStateChange.map(
            (event) => event.session?.user.id,
          ),
        ),
        onSignOut: () async {
          await _notifier.stop();
          if (context.mounted) await context.read<AuthCubit>().signOut();
        },
        live: _live,
      ),
    );
  }
}

class _StartupMessage extends StatelessWidget {
  const _StartupMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message, textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
