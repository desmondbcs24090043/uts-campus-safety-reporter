import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'features/auth/data/mock_auth_repository.dart';
import 'features/auth/data/supabase_auth_repository.dart';
import 'core/supabase_config.dart';

import 'features/auth/presentation/auth_cubit.dart';
import 'features/auth/presentation/auth_state.dart';
import 'features/auth/presentation/login_page.dart';

import 'features/reports/data/demo_reports_repository.dart';
import 'features/reports/presentation/reports_bloc.dart';
import 'features/reports/presentation/reports_event.dart';
import 'preview_integrated/preview_app_integrated.dart';
import 'preview/preview_theme.dart';
import 'preview/app_appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 恢复 UI 主题设置
  await AppAppearance.restore();
  
  // Without env.json (e.g. in widget tests) run on the mock repository.
  if (SupabaseConfig.isConfigured) {
    await SupabaseConfig.initialize();
  }

  runApp(
    BlocProvider(
      create: (_) {
        if (!SupabaseConfig.isConfigured) {
          return AuthCubit(MockAuthRepository());
        }
        return AuthCubit(SupabaseAuthRepository())..checkSession();
      },
      child: const AuthDashboardPreview(),
    ),
  );
}

class AuthDashboardPreview extends StatelessWidget {
  const AuthDashboardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        // 如果已登录
        if (state is AuthAuthenticated) {
          if (state.role == 'student') {
            return BlocProvider(
              create: (_) =>
                  ReportsBloc(DemoReportsRepository())
                    ..add(const ReportsRequested()),
              child: CampusSafetyIntegratedPreviewApp(
                onSignOut: () => context.read<AuthCubit>().signOut(),
              ),
            );
          }

          // 如果是管理员角色登录（目前学生端不支持）
          return MaterialApp(
            theme: buildPreviewTheme(dark: false),
            darkTheme: buildPreviewTheme(dark: true),
            themeMode: AppAppearance.isDark ? ThemeMode.dark : ThemeMode.light,
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Admin dashboard is not integrated yet.'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<AuthCubit>().signOut(),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        // 未登录状态，显示登录页
        return MaterialApp(
          theme: buildPreviewTheme(dark: false),
          darkTheme: buildPreviewTheme(dark: true),
          themeMode: AppAppearance.isDark ? ThemeMode.dark : ThemeMode.light,
          debugShowCheckedModeBanner: false,
          title: 'Campus Safety Reporter',
          // 4. 把 demoMode 改为 false，确保使用真实的表单验证和网络请求
          home: const LoginPage(demoMode: false),
        );
      },
    );
  }
}