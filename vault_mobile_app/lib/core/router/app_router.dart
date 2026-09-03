import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/splash/splash_screen.dart';
import '../../presentation/onboarding/onboarding_screen.dart';
import '../../presentation/auth/screens/login_screen.dart';
import '../../presentation/auth/screens/signup_screen.dart';
import '../../presentation/auth/screens/forgot_password_screen.dart';
import '../../presentation/auth/screens/verify_email_screen.dart';
import '../../presentation/vault/screens/encode_screen.dart';
import '../../presentation/vault/screens/decode_screen.dart';
import '../../presentation/history/screens/history_screen.dart';
import '../../presentation/profile/screens/profile_screen.dart';
import '../../presentation/profile/screens/settings_screen.dart';
import '../../presentation/common/widgets/vault_bottom_nav.dart';
import '../../presentation/auth/providers/auth_provider.dart';

const _publicRoutes = ['/splash', '/onboarding', '/auth/login', '/auth/signup', '/auth/forgot-password', '/auth/verify-email'];

class VaultRouter {
  static final rootNavigatorKey = GlobalKey<NavigatorState>();

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/splash',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final isAuthenticated = authProvider.isAuthenticated;
        final isAuthLoading = authProvider.state == AuthState.loading;
        final location = state.uri.toString();

        if (isAuthLoading && location == '/splash') return null;

        if (isAuthenticated && _publicRoutes.contains(location)) {
          return '/embed';
        }

        if (!isAuthenticated && !_publicRoutes.contains(location)) {
          return '/auth/login';
        }

        return null;
      },
      routes: [
        GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: '/auth/login', builder: (_, _) => const LoginScreen()),
        GoRoute(path: '/auth/signup', builder: (_, _) => const SignupScreen()),
        GoRoute(path: '/auth/forgot-password', builder: (_, _) => const ForgotPasswordScreen()),
        GoRoute(path: '/auth/verify-email', builder: (_, _) => const VerifyEmailScreen()),
        ShellRoute(
          builder: (_, _, child) => VaultShell(child: child),
          routes: [
            GoRoute(path: '/embed', builder: (_, _) => const EncodeScreen()),
            GoRoute(path: '/extract', builder: (_, _) => const DecodeScreen()),
            GoRoute(path: '/history', builder: (_, _) => const HistoryScreen()),
            GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
            GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
          ],
        ),
      ],
    );
  }
}

class VaultShell extends StatelessWidget {
  final Widget child;
  const VaultShell({super.key, required this.child});

  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/extract')) return 1;
    if (location.startsWith('/history')) return 2;
    if (location.startsWith('/profile') || location.startsWith('/settings')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _getCurrentIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: VaultBottomNav(
        currentIndex: currentIndex,
        onTap: (index) {
          switch (index) {
            case 0: context.go('/embed');
            case 1: context.go('/extract');
            case 2: context.go('/history');
            case 3: context.go('/profile');
          }
        },
      ),
    );
  }
}
