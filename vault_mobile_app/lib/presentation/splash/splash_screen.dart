import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../auth/providers/auth_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _taglineController;
  late AnimationController _shieldController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _taglineOpacity;
  late Animation<Offset> _taglineSlide;
  late Animation<double> _shieldRotation;
  late Animation<double> _shieldScale;

  @override
  void initState() {
    super.initState();
    _logoController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _taglineController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _shieldController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

    _logoScale = Tween<double>(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _logoController, curve: Curves.elasticOut));
    _logoOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _logoController, curve: const Interval(0.0, 0.5)));

    _taglineOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _taglineController, curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));
    _taglineSlide = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(CurvedAnimation(parent: _taglineController, curve: Curves.easeOutCubic));

    _shieldRotation = Tween<double>(begin: -0.1, end: 0.0).animate(CurvedAnimation(parent: _shieldController, curve: Curves.easeOutCubic));
    _shieldScale = Tween<double>(begin: 0.8, end: 1.0).animate(CurvedAnimation(parent: _shieldController, curve: Curves.easeOutCubic));

    _startAnimation();
  }

  void _startAnimation() async {
    _shieldController.forward();
    await Future.delayed(const Duration(milliseconds: 200));
    _logoController.forward();
    await Future.delayed(const Duration(milliseconds: 600));
    _taglineController.forward();
    await Future.delayed(const Duration(milliseconds: 2000));
    _navigate();
  }

  void _navigate() {
    if (!mounted) return;
    final auth = context.read<AuthProvider>();
    if (auth.isAuthenticated) {
      Navigator.of(context).pushReplacementNamed('/vault');
    } else {
      Navigator.of(context).pushReplacementNamed('/onboarding');
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _taglineController.dispose();
    _shieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [VaultColors.backgroundDark, VaultColors.primaryDarker, VaultColors.backgroundDark],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            AnimatedBuilder(
              animation: _shieldController,
              builder: (_, _) => Transform.rotate(
                angle: _shieldRotation.value,
                child: Transform.scale(
                  scale: _shieldScale.value,
                  child: AnimatedBuilder(
                    animation: _logoController,
                    builder: (_, _) => Transform.scale(
                      scale: _logoScale.value,
                      child: Opacity(
                        opacity: _logoOpacity.value,
                        child: Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [VaultColors.primary, VaultColors.accent]),
                            boxShadow: [BoxShadow(color: VaultColors.accent.withValues(alpha: 0.3), blurRadius: 30, spreadRadius: 5)],
                          ),
                          child: const Icon(Icons.shield_rounded, size: 48, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            AnimatedBuilder(
              animation: _logoController,
              builder: (_, _) => Opacity(
                opacity: _logoOpacity.value,
                child: Text('VAULT', style: GoogleFonts.playfairDisplay(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 6)),
              ),
            ),
            const SizedBox(height: 12),
            SlideTransition(
              position: _taglineSlide,
              child: FadeTransition(
                opacity: _taglineOpacity,
                child: Text('Secure Steganography Platform', style: GoogleFonts.inter(fontSize: 14, color: VaultColors.textSecondary, letterSpacing: 2, fontWeight: FontWeight.w300)),
              ),
            ),
            const Spacer(flex: 3),
            FadeTransition(
              opacity: _taglineOpacity,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 24, height: 1, color: VaultColors.borderDark),
                    const SizedBox(width: 12),
                    Text('AES-256 · LSB · Steganography', style: GoogleFonts.inter(fontSize: 10, color: VaultColors.textMuted, letterSpacing: 2)),
                    const SizedBox(width: 12),
                    Container(width: 24, height: 1, color: VaultColors.borderDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
