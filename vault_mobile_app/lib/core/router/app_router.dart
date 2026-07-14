import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/splash/splash_screen.dart';
import '../../presentation/onboarding/onboarding_screen.dart';
import '../../presentation/auth/screens/login_screen.dart';
import '../../presentation/auth/screens/signup_screen.dart';
import '../../presentation/auth/screens/forgot_password_screen.dart';
import '../../presentation/auth/screens/verify_email_screen.dart';
import '../../presentation/vault/screens/vault_home_screen.dart';
import '../../presentation/vault/screens/add_vault_item_screen.dart';
import '../../presentation/vault/screens/encode_screen.dart';
import '../../presentation/vault/screens/decode_screen.dart';
import '../../presentation/vault/screens/vault_item_detail_screen.dart';
import '../../presentation/profile/screens/profile_screen.dart';
import '../../presentation/profile/screens/settings_screen.dart';
import '../../presentation/common/widgets/vault_bottom_nav.dart';

class VaultRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/splash',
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
          GoRoute(path: '/vault', builder: (_, _) => const VaultHomeScreen()),
          GoRoute(path: '/vault/add', builder: (_, _) => const AddVaultItemScreen()),
          GoRoute(path: '/vault/encode', builder: (_, _) => const EncodeScreen()),
          GoRoute(path: '/vault/decode', builder: (_, _) => const DecodeScreen()),
          GoRoute(path: '/vault/:id', builder: (_, state) => VaultItemDetailScreen(itemId: state.pathParameters['id']!)),
        ],
      ),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    ],
  );
}

class VaultShell extends StatelessWidget {
  final Widget child;
  const VaultShell({super.key, required this.child});

  int _getCurrentIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.toString();
    if (location.startsWith('/vault/encode') || location.startsWith('/vault/decode') || location.startsWith('/vault/add')) return 1;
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
            case 0: context.go('/vault');
            case 1: context.go('/vault/encode');
            case 2: context.go('/vault/decode');
            case 3: context.go('/profile');
          }
        },
      ),
    );
  }
}
